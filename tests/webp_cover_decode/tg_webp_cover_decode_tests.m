#import "tg_webp_cover_decode_tests.h"
#import "TGWebPDecode.h"
#import "TGWebPCoverLoader.h"
#import "UIImage+WebP.h"
#import "TGImageRender.h"
#import "UIKit.h"

#ifndef TG_WEBP_FIXTURE_DIR
#define TG_WEBP_FIXTURE_DIR ""
#endif

static const NSInteger TGWebPCoverCount = 40;
static const CGFloat TGWebPCoverSide = 64.0f;
static const CGFloat TGWebPCoverScale = 2.0f;

static NSArray *TGWebPFixturePaths(void) {
	NSArray *names = [[NSFileManager defaultManager]
		contentsOfDirectoryAtPath:@TG_WEBP_FIXTURE_DIR error:NULL];
	NSMutableArray *paths = [NSMutableArray arrayWithCapacity:TGWebPCoverCount];
	for (NSString *name in [names sortedArrayUsingSelector:@selector(compare:)]) {
		if ([name.pathExtension isEqualToString:@"webp"])
			[paths addObject:[@TG_WEBP_FIXTURE_DIR stringByAppendingPathComponent:name]];
	}
	return paths;
}

static UIImage *TGWebPOldCover(NSString *path) {
	@autoreleasepool {
		UIImage *decoded = [UIImage convertFromWebP:path compressedData:nil error:nil];
		if (!decoded)
			return nil;
		CGFloat width = decoded.size.width;
		CGFloat height = decoded.size.height;
		if (width <= 0 || height <= 0)
			return nil;
		CGFloat factor = MIN(TGWebPCoverSide / width, TGWebPCoverSide / height);
		CGSize target = CGSizeMake(floor(width * factor), floor(height * factor));
		if (target.width < 1 || target.height < 1)
			return nil;
		return TGRenderImage(target, NO, TGWebPCoverScale, ^{
			[decoded drawInRect:CGRectMake(0, 0, target.width, target.height)];
		});
	}
}

static TGWebPImageRender TGWebPTestRender(void) {
	return ^UIImage *(CGSize size, void (^draw)(void)) {
		return TGRenderImage(size, NO, TGWebPCoverScale, draw);
	};
}

static TGWebPImageRender TGWebPCountingRender(NSInteger *counter) {
	return ^UIImage *(CGSize size, void (^draw)(void)) {
		(*counter)++;
		return TGRenderImage(size, NO, TGWebPCoverScale, draw);
	};
}

static BOOL TGWebPWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:30.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.002]];
	return condition();
}

@interface TGWebPMainTicker : NSObject {
@public
	CFAbsoluteTime *lastTick;
	double *maxGap;
}
- (instancetype)initWithLastTick:(CFAbsoluteTime *)last maxGap:(double *)gap;
@end

@implementation TGWebPMainTicker

- (instancetype)initWithLastTick:(CFAbsoluteTime *)lastPointer maxGap:(double *)gapPointer {
	self = [super init];
	if (self) {
		lastTick = lastPointer;
		maxGap = gapPointer;
	}
	return self;
}

- (void)tick {
	CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
	if (*lastTick > 0) {
		double gap = (now - *lastTick) * 1000.0;
		if (gap > *maxGap)
			*maxGap = gap;
	}
	*lastTick = now;
}

@end

static NSTimer *TGWebPStartTicker(CFAbsoluteTime *lastTick, double *maxGap) {
	*lastTick = 0;
	*maxGap = 0;
	TGWebPMainTicker *target = [[TGWebPMainTicker alloc] initWithLastTick:lastTick maxGap:maxGap];
	NSTimer *ticker = [NSTimer timerWithTimeInterval:0.005 target:target
		selector:@selector(tick) userInfo:nil repeats:YES];
	[[NSRunLoop mainRunLoop] addTimer:ticker forMode:NSRunLoopCommonModes];
	[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.025]];
	return ticker;
}

TGTestOutcome TGWebPCoverDecodeTestMainThreadCostBeforeAndAfter(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *paths = TGWebPFixturePaths();
	TGTestExpectEqualInteger(&outcome, paths.count, TGWebPCoverCount,
		"the cover decode fixture set holds every WebP file");

	CFAbsoluteTime lastTick = 0;
	double syncGap = 0;
	NSTimer *ticker = TGWebPStartTicker(&lastTick, &syncGap);
	CFAbsoluteTime syncStarted = CFAbsoluteTimeGetCurrent();
	NSInteger syncDecoded = 0;
	for (NSString *path in paths) {
		if (TGWebPOldCover(path))
			syncDecoded++;
	}
	double syncCost = (CFAbsoluteTimeGetCurrent() - syncStarted) * 1000.0;
	[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.025]];
	[ticker invalidate];
	fprintf(stdout, "       WEBP_COVER_BEFORE_SYNC_MS %.2f\n", syncCost);
	fprintf(stdout, "       WEBP_COVER_BEFORE_MAIN_MAX_GAP_MS %.2f\n", syncGap);

	__block NSInteger delivered = 0;
	__block BOOL deliveredOnMain = YES;
	lastTick = 0;
	double asyncGap = 0;
	ticker = TGWebPStartTicker(&lastTick, &asyncGap);
	CFAbsoluteTime asyncStarted = CFAbsoluteTimeGetCurrent();
	for (NSString *path in paths) {
		TGWebPDecodeAndScale(path, TGWebPCoverSide, TGWebPCoverScale, nil, nil, ^(UIImage *image) {
			if (![NSThread isMainThread])
				deliveredOnMain = NO;
			if (image)
				delivered++;
		});
	}
	double enqueueCost = (CFAbsoluteTimeGetCurrent() - asyncStarted) * 1000.0;
	BOOL completed = TGWebPWait(^BOOL{ return delivered == TGWebPCoverCount; });
	double asyncCost = (CFAbsoluteTimeGetCurrent() - asyncStarted) * 1000.0;
	[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.025]];
	[ticker invalidate];
	fprintf(stdout, "       WEBP_COVER_AFTER_ENQUEUE_MS %.2f\n", enqueueCost);
	fprintf(stdout, "       WEBP_COVER_AFTER_TOTAL_MS %.2f\n", asyncCost);
	fprintf(stdout, "       WEBP_COVER_AFTER_MAIN_MAX_GAP_MS %.2f\n", asyncGap);

	TGTestExpectEqualInteger(&outcome, syncDecoded, TGWebPCoverCount,
		"the old synchronous path decodes every cover");
	TGTestExpectTrue(&outcome, completed, "every cover is delivered by the decode helper");
	TGTestExpectEqualInteger(&outcome, delivered, TGWebPCoverCount,
		"the decode helper delivers one image for each cover");
	TGTestExpectTrue(&outcome, deliveredOnMain, "every cover is delivered on the main thread");
	TGTestExpectTrue(&outcome, enqueueCost < syncCost / 2.0,
		"scheduling the decodes costs far less than decoding them on the main thread");
	TGTestExpectTrue(&outcome, asyncGap + 5.0 < syncGap / 2.0,
		"the main queue stays responsive while the covers are decoded off the main thread");
	return outcome;
}

TGTestOutcome TGWebPCoverDecodeTestResultMatchesOldPath(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *paths = TGWebPFixturePaths();
	for (NSInteger index = 0; index < 4 && index < (NSInteger)paths.count; index++) {
		NSString *path = paths[index];
		UIImage *oldCover = TGWebPOldCover(path);
		UIImage *newCover = TGWebPDecodeAndScaleNow(path, TGWebPCoverSide, TGWebPCoverScale,
			TGWebPTestRender());
		TGTestExpectTrue(&outcome, oldCover && newCover, "both decode paths return a cover");
		TGTestExpectTrue(&outcome, CGSizeEqualToSize(oldCover.size, newCover.size),
			"the decoded and scaled cover keeps the exact old target size");
		TGTestExpectTrue(&outcome,
			[UIImagePNGRepresentation(oldCover) isEqualToData:UIImagePNGRepresentation(newCover)],
			"the decoded and scaled cover is byte-for-byte the old cover");
	}

	NSString *path = paths.firstObject;
	UIImage *expected = TGWebPOldCover(path);
	__block UIImage *delivered = nil;
	TGWebPDecodeAndScale(path, TGWebPCoverSide, TGWebPCoverScale, nil, nil, ^(UIImage *image) {
		delivered = image;
	});
	TGTestExpectTrue(&outcome, TGWebPWait(^BOOL{ return delivered != nil; }),
		"the asynchronously delivered cover arrives");
	TGTestExpectTrue(&outcome,
		[UIImagePNGRepresentation(expected) isEqualToData:UIImagePNGRepresentation(delivered)],
		"the asynchronously delivered cover is byte-for-byte the old cover");
	return outcome;
}

TGTestOutcome TGWebPCoverDecodeTestDeliversInOrderAndHandlesMissingFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *paths = TGWebPFixturePaths();
	NSInteger count = MIN(12, (NSInteger)paths.count);
	NSMutableArray *expected = [NSMutableArray arrayWithCapacity:count];
	for (NSInteger index = 0; index < count; index++)
		[expected addObject:UIImagePNGRepresentation(TGWebPOldCover(paths[index]))];

	__block NSMutableArray *received = [NSMutableArray arrayWithCapacity:count + 1];
	for (NSInteger index = 0; index < count; index++) {
		TGWebPDecodeAndScale(paths[index], TGWebPCoverSide, TGWebPCoverScale, nil, nil, ^(UIImage *image) {
			[received addObject:image ? UIImagePNGRepresentation(image) : [NSNull null]];
		});
	}
	__block BOOL missingDelivered = NO;
	TGWebPDecodeAndScale(@"", TGWebPCoverSide, TGWebPCoverScale, nil, nil, ^(UIImage *image) {
		missingDelivered = YES;
		[received addObject:image ? UIImagePNGRepresentation(image) : [NSNull null]];
	});
	TGTestExpectTrue(&outcome,
		TGWebPWait(^BOOL{ return (NSInteger)received.count == count + 1 && missingDelivered; }),
		"every cover and the empty path are delivered");
	NSArray *prefix = received.count >= (NSUInteger)count
		? [received subarrayWithRange:NSMakeRange(0, (NSUInteger)count)] : @[];
	TGTestExpectTrue(&outcome, [prefix isEqualToArray:expected],
		"covers arrive in submission order and an empty path delivers no image");
	TGTestExpectTrue(&outcome, [received.lastObject isKindOfClass:NSNull.class],
		"an empty path yields a nil image to the caller");
	return outcome;
}

TGTestOutcome TGWebPCoverDecodeTestCoalescesRepeatedRequests(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *paths = TGWebPFixturePaths();
	TGTestExpectTrue(&outcome, paths.count > 0, "the cover decode fixture set is available");

	NSMutableSet *inFlight = [NSMutableSet set];
	__block NSInteger pathCalls = 0;
	__block void (^pendingPath)(NSString *path) = nil;
	__block NSInteger decodeCalls = 0;
	__block NSInteger delivered = 0;
	__block UIImage *sharedCover = nil;
	TGWebPCoverLoader *loader = [[TGWebPCoverLoader alloc] initWithInFlight:inFlight
		pathLoader:^(long long fileId, void (^completion)(NSString *path)) {
			pathCalls++;
			pendingPath = [completion copy];
		}
		scale:TGWebPCoverScale
		render:TGWebPCountingRender(&decodeCalls)];

	for (NSInteger index = 0; index < 3; index++) {
		[loader loadFileId:42 side:TGWebPCoverSide key:@"cover-key" completion:^(UIImage *image) {
			delivered++;
			if (!sharedCover)
				sharedCover = image;
		}];
	}
	TGTestExpectEqualInteger(&outcome, pathCalls, 1, "repeated requests for one key start one file download");
	TGTestExpectEqualInteger(&outcome, decodeCalls, 0, "nothing decodes while the file is still downloading");
	TGTestExpectTrue(&outcome, [inFlight containsObject:@"cover-key"], "the key stays in flight until final delivery");

	pendingPath(paths.firstObject);
	TGTestExpectTrue(&outcome, TGWebPWait(^BOOL{ return delivered == 3; }),
		"every caller for the same key receives the shared cover");
	TGTestExpectEqualInteger(&outcome, decodeCalls, 1, "the queued request decodes exactly once");
	TGTestExpectEqualInteger(&outcome, inFlight.count, 0, "the key leaves the in-flight set after final delivery");
	TGTestExpectTrue(&outcome, sharedCover != nil, "the shared cover is delivered");
	return outcome;
}

TGTestOutcome TGWebPCoverDecodeTestCancelledRequestSkipsDecode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *paths = TGWebPFixturePaths();
	NSMutableSet *inFlight = [NSMutableSet set];
	__block NSInteger pathCalls = 0;
	__block void (^pendingPath)(NSString *path) = nil;
	__block NSInteger decodeCalls = 0;
	__block NSInteger delivered = 0;
	TGWebPCoverLoader *loader = [[TGWebPCoverLoader alloc] initWithInFlight:inFlight
		pathLoader:^(long long fileId, void (^completion)(NSString *path)) {
			pathCalls++;
			pendingPath = [completion copy];
		}
		scale:TGWebPCoverScale
		render:TGWebPCountingRender(&decodeCalls)];

	[loader loadFileId:43 side:TGWebPCoverSide key:@"cancelled-key" completion:^(UIImage *image) {
		delivered++;
	}];
	[loader invalidate];
	TGTestExpectEqualInteger(&outcome, inFlight.count, 0, "invalidation releases every in-flight key");
	pendingPath(paths.firstObject);
	[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
	TGTestExpectEqualInteger(&outcome, decodeCalls, 0, "a cancelled request never decodes");
	TGTestExpectEqualInteger(&outcome, delivered, 0, "a cancelled request never delivers");

	[loader loadFileId:43 side:TGWebPCoverSide key:@"later-key" completion:^(UIImage *image) {
		delivered++;
	}];
	TGTestExpectEqualInteger(&outcome, pathCalls, 1, "an invalidated loader starts no further requests");
	return outcome;
}

TGTestOutcome TGWebPCoverDecodeTestTokenSkipsDecodeAndDelivery(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *paths = TGWebPFixturePaths();
	TGTestExpectTrue(&outcome, paths.count > 0, "the cover decode fixture set is available");

	TGWebPDecodeToken *token = [[TGWebPDecodeToken alloc] init];
	[token invalidate];
	__block NSInteger decodeCalls = 0;
	__block NSInteger delivered = 0;
	TGWebPDecodeAndScale(paths.firstObject, TGWebPCoverSide, TGWebPCoverScale,
		TGWebPCountingRender(&decodeCalls), token, ^(UIImage *image) {
			delivered++;
		});
	[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
	TGTestExpectEqualInteger(&outcome, decodeCalls, 0, "the helper does not decode for an invalid token");
	TGTestExpectEqualInteger(&outcome, delivered, 0, "the helper does not deliver for an invalid token");
	return outcome;
}
