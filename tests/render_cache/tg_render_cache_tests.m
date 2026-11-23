#import "tg_render_cache_tests.h"
#import "TGRenderCache.h"
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

static NSUInteger TGRenderFixtureSink = 0;
static NSUInteger TGRenderFixtureProduceCalls = 0;

static NSData *TGRenderFixtureBytes(void) {
	TGRenderFixtureProduceCalls++;
	const size_t side = 64;
	const size_t bytesPerRow = side * 4;
	CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
	CGContextRef context = CGBitmapContextCreate(NULL, side, side, 8, bytesPerRow,
		space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
	CGColorSpaceRelease(space);
	if (!context)
		return nil;
	CGContextSetRGBFillColor(context, 0.20f, 0.45f, 0.75f, 1.0f);
	CGContextFillRect(context, CGRectMake(0, 0, side, side));
	for (NSUInteger i = 0; i < 24; i++) {
		CGFloat x = (CGFloat)((i * 7) % 58);
		CGFloat y = (CGFloat)((i * 11) % 54);
		CGContextFillEllipseInRect(context, CGRectMake(x, y, 6, 6));
	}
	void *raw = CGBitmapContextGetData(context);
	NSData *bytes = [NSData dataWithBytes:raw length:bytesPerRow * side];
	CGContextRelease(context);
	return bytes;
}

TGTestOutcome TGRenderCacheTestCachedBytesMatchDirectBytes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGRenderCacheClear();
	TGRenderFixtureProduceCalls = 0;

	NSData *direct = TGRenderFixtureBytes();
	NSData *cached = TGRenderCacheValue(@"render-cache-identity", ^{
		return (id)TGRenderFixtureBytes();
	});
	TGTestExpectTrue(&outcome, direct.length == 64 * 64 * 4, "fixture must render real bitmap bytes");
	TGTestExpectTrue(&outcome, [direct isEqualToData:cached], "cached bytes must match a direct render byte for byte");
	TGTestExpectEqualInteger(&outcome, TGRenderFixtureProduceCalls, 2, "the first cache call must render once");

	NSUInteger callsBeforeHit = TGRenderFixtureProduceCalls;
	NSData *second = TGRenderCacheValue(@"render-cache-identity", ^{
		TGRenderFixtureProduceCalls++;
		return (id)nil;
	});
	TGTestExpectTrue(&outcome, second == cached, "a cache hit must return the identical object");
	TGTestExpectEqualInteger(&outcome, TGRenderFixtureProduceCalls, callsBeforeHit, "a cache hit must not render");

	TGRenderCacheClear();
	return outcome;
}

TGTestOutcome TGRenderCacheTestRepeatedRenderCostsMoreThanLookup(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	const NSUInteger iterations = 3000;

	CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger i = 0; i < iterations; i++)
		TGRenderFixtureSink += TGRenderFixtureBytes().length;
	CFAbsoluteTime uncached = CFAbsoluteTimeGetCurrent() - start;

	TGRenderCacheClear();
	start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger i = 0; i < iterations; i++)
		TGRenderFixtureSink += ((NSData *)TGRenderCacheValue(@"render-cache-cost", ^{
			return (id)TGRenderFixtureBytes();
		})).length;
	CFAbsoluteTime cached = CFAbsoluteTimeGetCurrent() - start;

	fprintf(stdout, "render_cache: uncached %.3f ms, cached %.3f ms (%.1fx)\n",
		uncached * 1000.0, cached * 1000.0, cached > 0 ? uncached / cached : 0.0);
	TGTestExpectTrue(&outcome, cached < uncached,
		"a content-keyed cache must cost less than re-rendering on every call");

	TGRenderCacheClear();
	return outcome;
}
