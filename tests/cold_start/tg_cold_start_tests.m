#import "tg_cold_start_tests.h"
#import "tg_cold_start_host_shim.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TGVersionedCache.h"
#import "../../src/Screens/ChatList/Cells/TGChatCellWidths.h"
#import "TGDiskCache.h"
#import "UIKit.h"
#import <Foundation/Foundation.h>
#import <CommonCrypto/CommonDigest.h>
#import <dispatch/dispatch.h>
#import <mach/mach_time.h>

static double TGColdStartMilliseconds(uint64_t begin, uint64_t end) {
	static mach_timebase_info_data_t info;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ mach_timebase_info(&info); });
	return (double)(end - begin) * (double)info.numer / (double)info.denom / 1000000.0;
}

static BOOL TGColdStartWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static NSArray *TGColdStartSnapshotRows(NSUInteger count) {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:count];
	for (NSUInteger i = 0; i < count; i++) {
		[rows addObject:TDFixtureJSON(@"chat", @{
			@"id" : @(7000000000LL + (long long)i),
			@"title" : [NSString stringWithFormat:@"Chat %lu", (unsigned long)i],
			@"type" : TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @(1000 + i) }),
			@"positions" : @[ TDFixtureJSON(@"chatPosition", @{
				@"list" : TDFixtureJSON(@"chatListMain", @{}),
				@"order" : [NSString stringWithFormat:@"%lld", (long long)((count - i) * 1048576LL)],
			}) ],
			@"unread_count" : @(i % 5),
			@"last_message" : TDFixtureJSON(@"message", @{
				@"id" : @(i + 1),
				@"date" : @(1700000000 + i),
				@"content" : TDFixtureJSON(@"messageText", @{
					@"text" : TDFixtureJSON(@"formattedText", @{
						@"text" : [NSString stringWithFormat:@"Message %lu", (unsigned long)i],
						@"entities" : @[],
					}),
				}),
			}),
		})];
	}
	return rows;
}

static NSArray *TGColdStartWidthTexts(NSUInteger count, NSString *prefix) {
	NSMutableArray *texts = [NSMutableArray arrayWithCapacity:count];
	for (NSUInteger i = 0; i < count; i++)
		[texts addObject:[NSString stringWithFormat:@"%@ %lu with a reasonably long text to measure",
			prefix, (unsigned long)i]];
	return texts;
}

static NSString *TGColdStartWidthKey(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
	unsigned char digest[CC_SHA256_DIGEST_LENGTH];
	CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
	NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
	for (NSInteger i = 0; i < CC_SHA256_DIGEST_LENGTH; i++)
		[hex appendFormat:@"%02x", digest[i]];
	return [NSString stringWithFormat:@"v2|%@|%.2f|%.1f|%.1fx%.1f|%ld|%ld|%@",
		font.fontName, font.pointSize, [UIScreen mainScreen].scale,
		limit.width, limit.height, (long)mode, (long)maxLines, hex];
}

static NSDictionary *TGColdStartExpectedEntries(NSArray *texts, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	NSMutableDictionary *entries = [NSMutableDictionary dictionaryWithCapacity:texts.count];
	for (NSString *text in texts) {
		CGSize size = TGColdStartExpectedSize(text, font);
		NSString *key = TGColdStartWidthKey(text, font, limit, mode, maxLines);
		entries[key] = @[ @(size.width), @(size.height) ];
	}
	return entries;
}

static NSDictionary *TGColdStartWidthsPlist(void) {
	NSString *path = [TGDiskCache snapshotPathForName:TGDiskCacheChatWidthsSnapshotName];
	NSData *data = [NSData dataWithContentsOfFile:path];
	if (!data.length)
		return nil;
	id plist = [NSPropertyListSerialization propertyListWithData:data
		options:NSPropertyListImmutable format:NULL error:NULL];
	return [plist isKindOfClass:NSDictionary.class] ? plist : nil;
}

static void TGColdStartRemoveWidthsPlist(void) {
	NSString *path = [TGDiskCache snapshotPathForName:TGDiskCacheChatWidthsSnapshotName];
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
}

static void TGColdStartEnsureWidthsLoaded(void) {
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		TGChatCellWidthsLoad(TGColdStartFreshMeasure);
	});
}

static CGSize TGColdStartCachedMeasure(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	return [text sizeWithFont:font constrainedToSize:limit lineBreakMode:mode];
}

static volatile BOOL gTGHostMeasureOnMain = YES;
static volatile BOOL gTGHostFinishOnMain = NO;
static volatile BOOL gTGHostApplyOnMain = NO;
static volatile NSInteger gTGHostMeasures = 0;
static volatile NSInteger gTGHostFinishes = 0;
static volatile NSInteger gTGHostApplies = 0;
static volatile BOOL gTGHostAdvanceGeneration = NO;

static void TGColdStartProbe(TGChatCellWidthsPhase phase) {
	if (phase == TGChatCellWidthsPhaseMeasure) {
		gTGHostMeasureOnMain = [NSThread isMainThread];
		gTGHostMeasures++;
		if (gTGHostAdvanceGeneration)
			TGChatCellWidthsAdvanceGeneration();
	} else if (phase == TGChatCellWidthsPhaseFinish) {
		gTGHostFinishOnMain = [NSThread isMainThread];
		gTGHostFinishes++;
	} else {
		gTGHostApplyOnMain = [NSThread isMainThread];
		gTGHostApplies++;
	}
}

static void TGColdStartResetProbe(void) {
	gTGHostMeasureOnMain = YES;
	gTGHostFinishOnMain = NO;
	gTGHostApplyOnMain = NO;
	gTGHostMeasures = 0;
	gTGHostFinishes = 0;
	gTGHostApplies = 0;
	gTGHostAdvanceGeneration = NO;
}

TGTestOutcome TGColdStartTestSnapshotParseCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *rows = TGColdStartSnapshotRows(200);

	uint64_t begin = mach_absolute_time();
	NSData *data = [NSJSONSerialization dataWithJSONObject:rows options:0 error:NULL];
	uint64_t serialized = mach_absolute_time();
	id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
	uint64_t parsedAt = mach_absolute_time();
	NSMutableArray *chats = [NSMutableArray arrayWithCapacity:[(NSArray *)parsed count]];
	for (id entry in (NSArray *)parsed) {
		TDChat *chat = [entry isKindOfClass:NSDictionary.class] ? [TDChat objectWithJSON:entry] : nil;
		if (chat.identifier)
			[chats addObject:chat];
	}
	uint64_t decoded = mach_absolute_time();

	fprintf(stdout, "PERF-COLD host snapshot bytes=%lu serialize=%.3fms parse=%.3fms decode=%.3fms total=%.3fms\n",
		(unsigned long)data.length,
		TGColdStartMilliseconds(begin, serialized),
		TGColdStartMilliseconds(serialized, parsedAt),
		TGColdStartMilliseconds(parsedAt, decoded),
		TGColdStartMilliseconds(begin, decoded));

	TGTestExpectTrue(&outcome, data.length > 0, "a 200-chat snapshot must serialize to a non-empty payload");
	TGTestExpectTrue(&outcome, [parsed isKindOfClass:NSArray.class] && [(NSArray *)parsed count] == 200,
		"the parsed snapshot must contain all 200 rows");
	TGTestExpectEqualInteger(&outcome, chats.count, 200,
		"every snapshot row must decode into a chat with an identifier");
	TGTestExpectEqualLongLong(&outcome, ((TDChat *)chats.firstObject).identifier, 7000000000LL,
		"the first decoded chat must keep the persisted id");
	return outcome;
}

TGTestOutcome TGColdStartTestWidthsPlistMatchesSynchronousPass(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	UIFont *font = [UIFont systemFontOfSize:14.0];
	CGSize limit = CGSizeMake(300.0, 20.0);
	NSLineBreakMode mode = NSLineBreakByWordWrapping;
	NSInteger lines = 1;
	NSArray *texts = TGColdStartWidthTexts(24, @"Plist");
	NSDictionary *expected = TGColdStartExpectedEntries(texts, font, limit, mode, lines);

	TGColdStartRemoveWidthsPlist();
	TGColdStartEnsureWidthsLoaded();
	for (NSString *text in texts)
		TGChatCellMeasure(text, font, limit, mode, lines, TGColdStartCachedMeasure);

	TGColdStartResetProbe();
	TGChatCellWidthsSetProbe(TGColdStartProbe);
	uint64_t begin = mach_absolute_time();
	TGChatCellWidthsVerify(TGChatCellWidthsCurrentGeneration());
	uint64_t dispatched = mach_absolute_time();
	BOOL written = TGColdStartWait(^{
		NSDictionary *plist = TGColdStartWidthsPlist();
		return (BOOL)(plist.count == expected.count);
	});
	TGChatCellWidthsSetProbe(NULL);
	NSDictionary *plist = TGColdStartWidthsPlist();

	fprintf(stdout, "PERF-COLD host widths dispatch=%.3fms persist=%.3fms keys=%lu\n",
		TGColdStartMilliseconds(begin, dispatched),
		TGColdStartMilliseconds(begin, mach_absolute_time()),
		(unsigned long)expected.count);

	TGTestExpectTrue(&outcome, written, "the real widths verifier writes its snapshot plist");
	TGTestExpectTrue(&outcome, [plist isEqualToDictionary:expected],
		"the widths plist is byte-for-byte equal in content to a synchronous measurement pass");
	BOOL cacheMatches = YES;
	for (NSString *text in texts) {
		CGSize size = TGChatCellMeasure(text, font, limit, mode, lines, TGColdStartCachedMeasure);
		CGSize wanted = TGColdStartExpectedSize(text, font);
		if (fabs(size.width - wanted.width) > 0.5 || fabs(size.height - wanted.height) > 0.5)
			cacheMatches = NO;
	}
	TGTestExpectTrue(&outcome, cacheMatches,
		"the in-memory widths cache holds the freshly measured values for every key");
	return outcome;
}

TGTestOutcome TGColdStartTestWidthVerificationRunsOffMain(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	UIFont *font = [UIFont systemFontOfSize:16.0];
	CGSize limit = CGSizeMake(280.0, 32.0);
	NSLineBreakMode mode = NSLineBreakByWordWrapping;
	NSArray *texts = TGColdStartWidthTexts(8, @"Thread");
	for (NSString *text in texts)
		TGChatCellMeasure(text, font, limit, mode, 1, TGColdStartCachedMeasure);

	TGColdStartResetProbe();
	TGChatCellWidthsSetProbe(TGColdStartProbe);
	uint64_t begin = mach_absolute_time();
	TGChatCellWidthsVerify(TGChatCellWidthsCurrentGeneration());
	BOOL applied = TGColdStartWait(^{ return (BOOL)(gTGHostApplies > 0); });
	double elapsed = TGColdStartMilliseconds(begin, mach_absolute_time());
	TGChatCellWidthsSetProbe(NULL);

	fprintf(stdout, "PERF-COLD host width verification measured=%ld applied=%ld %.3fms\n",
		(long)gTGHostMeasures, (long)gTGHostApplies, elapsed);

	TGTestExpectTrue(&outcome, applied, "the verifier reaches the main-queue application step");
	TGTestExpectTrue(&outcome, gTGHostMeasures > 0, "the verifier actually measures cached widths");
	TGTestExpectTrue(&outcome, gTGHostMeasureOnMain == NO,
		"every fresh width measurement runs off the main thread");
	TGTestExpectTrue(&outcome, gTGHostFinishOnMain && gTGHostApplyOnMain,
		"the verifier finishes and applies its results on the main thread");
	BOOL appliedValues = YES;
	for (NSString *text in texts) {
		CGSize size = TGChatCellMeasure(text, font, limit, mode, 1, TGColdStartCachedMeasure);
		CGSize wanted = TGColdStartExpectedSize(text, font);
		if (fabs(size.width - wanted.width) > 0.5 || fabs(size.height - wanted.height) > 0.5)
			appliedValues = NO;
	}
	TGTestExpectTrue(&outcome, appliedValues,
		"the main-queue step installs the measured widths into the live cache");
	return outcome;
}

TGTestOutcome TGColdStartTestWidthVerificationDiscardsStaleGeneration(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	UIFont *font = [UIFont systemFontOfSize:18.0];
	CGSize limit = CGSizeMake(240.0, 24.0);
	NSLineBreakMode mode = NSLineBreakByCharWrapping;
	NSArray *texts = TGColdStartWidthTexts(6, @"Stale");
	for (NSString *text in texts)
		TGChatCellMeasure(text, font, limit, mode, 1, TGColdStartCachedMeasure);

	NSMutableDictionary *before = [NSMutableDictionary dictionaryWithCapacity:texts.count];
	for (NSString *text in texts)
		before[text] = [NSValue valueWithCGSize:TGChatCellMeasure(text, font, limit, mode, 1, TGColdStartCachedMeasure)];

	TGColdStartResetProbe();
	gTGHostAdvanceGeneration = YES;
	TGChatCellWidthsSetProbe(TGColdStartProbe);
	int32_t generation = TGChatCellWidthsCurrentGeneration();
	TGChatCellWidthsVerify(generation);
	BOOL finished = TGColdStartWait(^{ return (BOOL)(gTGHostFinishes > 0); });
	TGChatCellWidthsSetProbe(NULL);

	TGTestExpectTrue(&outcome, finished, "the stale verifier still reaches its main-queue completion");
	TGTestExpectTrue(&outcome, gTGHostMeasures > 0, "the stale pass measured widths before being abandoned");
	TGTestExpectTrue(&outcome, gTGHostApplies == 0,
		"a generation change during measurement discards the stale result on the main thread");
	BOOL unchanged = YES;
	for (NSString *text in texts) {
		CGSize size = TGChatCellMeasure(text, font, limit, mode, 1, TGColdStartCachedMeasure);
		CGSize earlier = [before[text] CGSizeValue];
		if (fabs(size.width - earlier.width) > 0.5 || fabs(size.height - earlier.height) > 0.5)
			unchanged = NO;
	}
	TGTestExpectTrue(&outcome, unchanged,
		"the live cache keeps the pre-switch widths after the stale result is dropped");
	return outcome;
}

TGTestOutcome TGColdStartTestFoldersPlistCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:8];
	for (NSInteger i = 0; i < 8; i++)
		[rows addObject:@{@"id" : @(i + 1), @"title" : [NSString stringWithFormat:@"Folder %ld", (long)i]}];
	NSDictionary *envelope = TGVersionedEnvelopeForPayload(rows, 1);
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:envelope
		format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
	NSString *directory = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
	NSString *path = [directory stringByAppendingPathComponent:@"tg-cold-start-folders.plist"];
	[data writeToFile:path atomically:YES];

	uint64_t begin = mach_absolute_time();
	id payload = TGVersionedPayloadAtPath(path, 1, @"folder list");
	uint64_t parsed = mach_absolute_time();
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];

	fprintf(stdout, "PERF-COLD host folders bytes=%lu read+parse=%.3fms\n",
		(unsigned long)data.length, TGColdStartMilliseconds(begin, parsed));

	TGTestExpectTrue(&outcome, [payload isKindOfClass:NSArray.class],
		"the folder envelope must return its array payload");
	TGTestExpectEqualInteger(&outcome, [(NSArray *)payload count], 8,
		"the folder envelope must keep all folders");
	return outcome;
}
