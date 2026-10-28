#import "TGChatCellWidths.h"
#import "TGChatListViewController.h"
#import "TGDiskCache.h"
#import "TGEmoji.h"
#import "AppDelegate.h"
#import <CommonCrypto/CommonDigest.h>
#import <CoreText/CoreText.h>

static NSString *const TGChatCellWidthsKeyPrefix = @"v2|";

static NSDictionary *TGChatCellWidthsOnDisk = nil;
static NSMutableDictionary *TGChatCellWidthsStored = nil;
static NSMutableDictionary *TGChatCellWidthsUsed = nil;
static NSUInteger TGChatCellWidthsStoredHits = 0;
static NSUInteger TGChatCellWidthsMeasured = 0;
static double TGChatCellWidthsMeasuredMs = 0;
static int32_t TGChatCellWidthsGeneration = 0;

static NSString *TGChatCellWidthsDigest(NSString *text) {
	NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
	unsigned char out[CC_SHA256_DIGEST_LENGTH];
	CC_SHA256(data.bytes, (CC_LONG)data.length, out);
	NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
	for (NSInteger i = 0; i < CC_SHA256_DIGEST_LENGTH; i++)
		[hex appendFormat:@"%02x", out[i]];
	return hex;
}

static NSString *TGChatCellWidthsKey(NSString *text, UIFont *font, CGSize limit, NSLineBreakMode mode, NSInteger maxLines) {
	return [NSString stringWithFormat:@"%@%@|%.2f|%.1f|%.1fx%.1f|%ld|%ld|%@", TGChatCellWidthsKeyPrefix, font.fontName, font.pointSize,
		[UIScreen mainScreen].scale, limit.width, limit.height, (long)mode, (long)maxLines, TGChatCellWidthsDigest(text)];
}

static void TGChatCellWidthsSave(NSDictionary *entries) {
	NSString *path = [TGDiskCache snapshotPathForName:TGDiskCacheChatWidthsSnapshotName];
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:entries
		format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
	if (!data)
		return;
	int32_t generation = __sync_fetch_and_add(&TGChatCellWidthsGeneration, 0);
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		if (generation != __sync_fetch_and_add(&TGChatCellWidthsGeneration, 0))
			return;
		[TGDiskCache writeData:data toProtectedPath:path];
	});
}

static void TGChatCellWidthsCompareCoreText(NSDictionary *used, double uikitMs, CGSize uikit) {
	NSString *text = used[@"text"];
	UIFont *font = used[@"font"];
	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	CTFontRef ctFont = CTFontCreateWithName((__bridge CFStringRef)font.fontName, font.pointSize, NULL);
	NSAttributedString *attributed = [[NSAttributedString alloc] initWithString:text
		attributes:@{ (__bridge NSString *)kCTFontAttributeName : (__bridge id)ctFont }];
	CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
	CGFloat ctWidth = CTLineGetTypographicBounds(line, NULL, NULL, NULL);
	CFRelease(line);
	CFRelease(ctFont);
	double ctMs = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
	TGMarkLaunchStage([NSString stringWithFormat:@"chat width ct: %.1f ms (width %.1f), uikit: %.1f ms (width %.1f), chars %lu",
		ctMs, ctWidth, uikitMs, uikit.width, (unsigned long)text.length]);
}

static void TGChatCellWidthsVerify(int32_t generation) {
	if (generation != TGChatCellWidthsGeneration)
		return;
	NSMutableDictionary *entries = [NSMutableDictionary dictionaryWithCapacity:TGChatCellWidthsUsed.count];
	NSUInteger changed = 0;
	double slowestMs = 0;
	NSString *slowest = nil;
	for (NSString *key in TGChatCellWidthsUsed) {
		NSDictionary *used = TGChatCellWidthsUsed[key];
		CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
		CGSize fresh = TGEmojiTextSizeUncached(used[@"text"], used[@"font"], [used[@"limit"] CGSizeValue],
			(NSLineBreakMode)[used[@"mode"] integerValue], [used[@"lines"] integerValue]);
		double ms = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
		NSArray *old = TGChatCellWidthsStored[key];
		if (!old || fabs([old[0] doubleValue] - fresh.width) > 0.5 || fabs([old[1] doubleValue] - fresh.height) > 0.5)
			changed++;
		NSArray *value = @[ @(fresh.width), @(fresh.height) ];
		TGChatCellWidthsStored[key] = value;
		entries[key] = value;
		if (ms > slowestMs) {
			slowestMs = ms;
			slowest = key;
		}
	}
	TGMarkLaunchStage([NSString stringWithFormat:@"chat widths verified: %lu keys, %lu changed, slowest %.1f ms",
		(unsigned long)entries.count, (unsigned long)changed, slowestMs]);
	if (slowest && slowestMs > 3.0) {
		NSDictionary *used = TGChatCellWidthsUsed[slowest];
		CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
		CGSize uikit = [used[@"text"] sizeWithFont:used[@"font"] constrainedToSize:[used[@"limit"] CGSizeValue]
			lineBreakMode:(NSLineBreakMode)[used[@"mode"] integerValue]];
		TGChatCellWidthsCompareCoreText(used, (CFAbsoluteTimeGetCurrent() - started) * 1000.0, uikit);
	}
	if (![entries isEqualToDictionary:TGChatCellWidthsOnDisk]) {
		TGChatCellWidthsOnDisk = entries;
		TGChatCellWidthsSave(entries);
	}
}

static NSDictionary *TGChatCellWidthsReadDisk(void) {
	NSString *path = [TGDiskCache snapshotPathForName:TGDiskCacheChatWidthsSnapshotName];
	NSData *data = [NSData dataWithContentsOfFile:path];
	id plist = data.length ? [NSPropertyListSerialization propertyListWithData:data
		options:NSPropertyListImmutable format:NULL error:NULL] : nil;
	if (![plist isKindOfClass:NSDictionary.class])
		return @{};
	for (NSString *key in plist) {
		if (![key hasPrefix:TGChatCellWidthsKeyPrefix]) {
			[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
			return @{};
		}
	}
	return plist;
}

void TGChatCellWidthsLoad(void) {
	TGChatCellWidthsOnDisk = TGChatCellWidthsReadDisk();
	TGChatCellWidthsStored = [TGChatCellWidthsOnDisk mutableCopy];
	TGChatCellWidthsUsed = [NSMutableDictionary dictionary];
	[[NSNotificationCenter defaultCenter] addObserverForName:TGDiskCacheAccountScopeChangedNotification
		object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *__unused note) {
			__sync_add_and_fetch(&TGChatCellWidthsGeneration, 1);
			TGChatCellWidthsOnDisk = TGChatCellWidthsReadDisk();
			TGChatCellWidthsStored = [TGChatCellWidthsOnDisk mutableCopy];
			TGChatCellWidthsUsed = [NSMutableDictionary dictionary];
		}];
	int32_t generation = TGChatCellWidthsGeneration;
	__block id token = [[NSNotificationCenter defaultCenter] addObserverForName:TGChatListFirstLayoutCommittedNotification
		object:nil queue:nil usingBlock:^(NSNotification *__unused note) {
			[[NSNotificationCenter defaultCenter] removeObserver:token];
			TGMarkLaunchStage([NSString stringWithFormat:@"chat widths at first layout: %lu stored, %lu measured in %.1f ms",
				(unsigned long)TGChatCellWidthsStoredHits, (unsigned long)TGChatCellWidthsMeasured,
				TGChatCellWidthsMeasuredMs]);
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
				dispatch_get_main_queue(), ^{
					TGChatCellWidthsVerify(generation);
				});
		}];
}

CGSize TGChatCellMeasure(NSString *text, UIFont *font, CGSize limit, NSLineBreakMode mode, NSInteger maxLines) {
	if (!text.length)
		return TGEmojiTextSize(text, font, limit, mode, maxLines);
	if (!TGChatCellWidthsStored)
		TGChatCellWidthsStored = [NSMutableDictionary dictionary];
	if (!TGChatCellWidthsUsed)
		TGChatCellWidthsUsed = [NSMutableDictionary dictionary];
	NSString *key = TGChatCellWidthsKey(text, font, limit, mode, maxLines);
	if (!TGChatCellWidthsUsed[key])
		TGChatCellWidthsUsed[key] = @{
			@"text" : [text copy],
			@"font" : font,
			@"limit" : [NSValue valueWithCGSize:limit],
			@"mode" : @(mode),
			@"lines" : @(maxLines),
		};
	NSArray *stored = TGChatCellWidthsStored[key];
	if (stored) {
		TGChatCellWidthsStoredHits++;
		return CGSizeMake([stored[0] doubleValue], [stored[1] doubleValue]);
	}
	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	CGSize size = TGEmojiTextSize(text, font, limit, mode, maxLines);
	TGChatCellWidthsMeasuredMs += (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
	TGChatCellWidthsMeasured++;
	TGChatCellWidthsStored[key] = @[ @(size.width), @(size.height) ];
	return size;
}
