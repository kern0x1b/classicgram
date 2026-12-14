#import "TGChatCellWidths.h"
#import "TGNotificationCatalog.h"
#import "TGDiskCache.h"
#import "AppDelegate.h"
#import <CommonCrypto/CommonDigest.h>

static NSString *const TGChatCellWidthsKeyPrefix = @"v2|";

static NSDictionary *TGChatCellWidthsOnDisk = nil;
static NSMutableDictionary *TGChatCellWidthsStored = nil;
static NSMutableDictionary *TGChatCellWidthsUsed = nil;
static int32_t TGChatCellWidthsGeneration = 0;
static TGChatCellWidthsProbe TGChatCellWidthsProbeHook = NULL;
static TGChatCellTextMeasure TGChatCellWidthsFreshMeasure = NULL;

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

void TGChatCellWidthsVerify(int32_t generation) {
	if (generation != TGChatCellWidthsGeneration)
		return;
	NSDictionary *used = [TGChatCellWidthsUsed copy];
	NSDictionary *stored = [TGChatCellWidthsStored copy];
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		NSMutableDictionary *entries = [NSMutableDictionary dictionaryWithCapacity:used.count];
		NSUInteger changed = 0;
		double slowestMs = 0;
		for (NSString *key in used) {
			NSDictionary *item = used[key];
			CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
			CGSize fresh = TGChatCellWidthsFreshMeasure(item[@"text"], item[@"font"], [item[@"limit"] CGSizeValue],
				(NSLineBreakMode)[item[@"mode"] integerValue], [item[@"lines"] integerValue]);
			if (TGChatCellWidthsProbeHook)
				TGChatCellWidthsProbeHook(TGChatCellWidthsPhaseMeasure);
			double ms = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
			NSArray *old = stored[key];
			if (!old || fabs([old[0] doubleValue] - fresh.width) > 0.5 || fabs([old[1] doubleValue] - fresh.height) > 0.5)
				changed++;
			NSArray *value = @[ @(fresh.width), @(fresh.height) ];
			entries[key] = value;
			if (ms > slowestMs)
				slowestMs = ms;
		}
		dispatch_async(dispatch_get_main_queue(), ^{
			if (TGChatCellWidthsProbeHook)
				TGChatCellWidthsProbeHook(TGChatCellWidthsPhaseFinish);
			if (generation != TGChatCellWidthsGeneration)
				return;
			if (TGChatCellWidthsProbeHook)
				TGChatCellWidthsProbeHook(TGChatCellWidthsPhaseApply);
			TGMarkLaunchStage([NSString stringWithFormat:@"chat widths verified: %lu keys, %lu changed, slowest %.1f ms",
				(unsigned long)entries.count, (unsigned long)changed, slowestMs]);
			[TGChatCellWidthsStored addEntriesFromDictionary:entries];
			if (![entries isEqualToDictionary:TGChatCellWidthsOnDisk]) {
				TGChatCellWidthsOnDisk = entries;
				TGChatCellWidthsSave(entries);
			}
		});
	});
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

void TGChatCellWidthsLoad(TGChatCellTextMeasure fresh) {
	TGChatCellWidthsFreshMeasure = fresh;
	TGChatCellWidthsOnDisk = TGChatCellWidthsReadDisk();
	TGChatCellWidthsStored = [TGChatCellWidthsOnDisk mutableCopy];
	TGChatCellWidthsUsed = [NSMutableDictionary dictionary];
	[TGDiskCacheAccountScopeChanged observeOnMainQueue:^{
		__sync_add_and_fetch(&TGChatCellWidthsGeneration, 1);
		TGChatCellWidthsOnDisk = TGChatCellWidthsReadDisk();
		TGChatCellWidthsStored = [TGChatCellWidthsOnDisk mutableCopy];
		TGChatCellWidthsUsed = [NSMutableDictionary dictionary];
	}];
	int32_t generation = TGChatCellWidthsGeneration;
	__block id token = [TGChatListFirstLayoutCommitted observe:^{
		[[NSNotificationCenter defaultCenter] removeObserver:token];
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
				TGChatCellWidthsVerify(generation);
			});
	}];
}

CGSize TGChatCellMeasure(NSString *text, UIFont *font, CGSize limit, NSLineBreakMode mode, NSInteger maxLines, TGChatCellTextMeasure measure) {
	if (!text.length)
		return measure(text, font, limit, mode, maxLines);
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
	if (stored)
		return CGSizeMake([stored[0] doubleValue], [stored[1] doubleValue]);
	CGSize size = measure(text, font, limit, mode, maxLines);
	TGChatCellWidthsStored[key] = @[ @(size.width), @(size.height) ];
	return size;
}

int32_t TGChatCellWidthsCurrentGeneration(void) {
	return __sync_fetch_and_add(&TGChatCellWidthsGeneration, 0);
}

void TGChatCellWidthsAdvanceGeneration(void) {
	__sync_add_and_fetch(&TGChatCellWidthsGeneration, 1);
}

void TGChatCellWidthsSetProbe(TGChatCellWidthsProbe probe) {
	TGChatCellWidthsProbeHook = probe;
}
