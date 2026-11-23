#import "tg_sticker_answer_decode_tests.h"
#import "TDFixtures.h"
#import "TDAnswer.h"
#import "TDError.h"
#import "TDStickerSets.h"
#import "TDStickerSet.h"
#import "TDStickerSetInfo.h"
#import "TDUpdate.h"
#import "TDUpdateStickerSet.h"
#import "TDObject+Decode.h"
#import "TGDecodeFault.h"
#import <dispatch/dispatch.h>

static const NSInteger TGStickerAnswerSetCount = 80;
static const NSInteger TGStickerAnswerCoverCount = 8;

static BOOL TGStickerAnswerWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:10.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static NSDictionary *TGStickerAnswerLarge(void) {
	NSMutableArray *covers = [NSMutableArray arrayWithCapacity:TGStickerAnswerCoverCount];
	for (NSInteger sticker = 0; sticker < TGStickerAnswerCoverCount; sticker++)
		[covers addObject:TDFixtureJSON(@"sticker", @{
			@"id" : [@(1000 + sticker) stringValue],
			@"set_id" : @"7000",
		})];

	NSMutableArray *sets = [NSMutableArray arrayWithCapacity:TGStickerAnswerSetCount];
	for (NSInteger set = 0; set < TGStickerAnswerSetCount; set++) {
		[sets addObject:TDFixtureJSON(@"stickerSetInfo", @{
			@"id" : [@(7000 + set) stringValue],
			@"title" : [NSString stringWithFormat:@"Set %ld", (long)set],
			@"size" : @(TGStickerAnswerCoverCount),
			@"covers" : covers,
		})];
	}

	return TDFixtureJSON(@"stickerSets", @{ @"total_count" : @(TGStickerAnswerSetCount), @"sets" : sets });
}

static BOOL gStickerAnswerProbeDecodedOnMain = YES;
static CFAbsoluteTime gStickerAnswerLastTick = 0;
static double gStickerAnswerMaxGapMs = 0;

static NSDictionary *TGStickerAnswerLargeUpdate(void) {
	NSMutableArray *stickers = [NSMutableArray arrayWithCapacity:TGStickerAnswerCoverCount * TGStickerAnswerSetCount];
	for (NSInteger set = 0; set < TGStickerAnswerSetCount; set++) {
		for (NSInteger sticker = 0; sticker < TGStickerAnswerCoverCount; sticker++)
			[stickers addObject:TDFixtureJSON(@"sticker", @{
				@"id" : [@(1000 + set * TGStickerAnswerCoverCount + sticker) stringValue],
				@"set_id" : [@(7000 + set) stringValue],
			})];
	}

	return TDFixtureJSON(@"updateStickerSet", @{
		@"sticker_set" : TDFixtureJSON(@"stickerSet", @{
			@"id" : @"7000",
			@"title" : @"Large set",
			@"name" : @"large_set",
			@"stickers" : stickers,
		}),
	});
}

@interface TGStickerAnswerProbe : TDStickerSets
@end

@implementation TGStickerAnswerProbe

+ (instancetype)objectWithJSON:(id)json error:(TDError **)error {
	gStickerAnswerProbeDecodedOnMain = [NSThread isMainThread];
	return [super objectWithJSON:json error:error];
}

@end

TGTestOutcome TGStickerAnswerDecodeTestLargeAnswerCostOnCallingThread(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *answer = TGStickerAnswerLarge();

	TDError *error = nil;
	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	TDStickerSets *sets = (TDStickerSets *)TDDecodeAnswer(answer, [TDStickerSets class], &error);
	double cost = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
	fprintf(stdout, "       STICKER_ANSWER_SYNC_DECODE_MS %.2f\n", cost);

	TGTestExpectTrue(&outcome, [sets isKindOfClass:TDStickerSets.class],
		"a large stickerSets answer decodes into typed sticker sets");
	TGTestExpectEqualInteger(&outcome, sets.sets.count, TGStickerAnswerSetCount,
		"the large answer carries every sticker set");
	TGTestExpectEqualInteger(&outcome, [sets.sets[0] covers].count, TGStickerAnswerCoverCount,
		"the large answer carries every sticker in each set");
	TGTestExpectTrue(&outcome, error == nil, "the large answer decodes without an error");

	return outcome;
}

TGTestOutcome TGStickerAnswerDecodeTestLargeUpdateCostOnCallingThread(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *answer = TGStickerAnswerLargeUpdate();

	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	TDUpdate *update = [TDUpdate decodeJSON:answer source:TGDecodeSourceUpdate];
	double cost = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
	fprintf(stdout, "       STICKER_UPDATE_SYNC_DECODE_MS %.2f\n", cost);

	TDStickerSet *set = [(TDUpdateStickerSet *)update stickerSet];
	TGTestExpectTrue(&outcome, [update isKindOfClass:TDUpdateStickerSet.class],
		"a large updateStickerSet decodes into a typed update");
	TGTestExpectEqualInteger(&outcome, set.stickers.count, TGStickerAnswerSetCount * TGStickerAnswerCoverCount,
		"the update decodes every sticker it carries");

	return outcome;
}

TGTestOutcome TGStickerAnswerDecodeTestLargeAnswerDecodesOffMain(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *answer = TGStickerAnswerLarge();

	gStickerAnswerProbeDecodedOnMain = YES;
	gStickerAnswerLastTick = 0;
	gStickerAnswerMaxGapMs = 0;
	dispatch_source_t ticker = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
	dispatch_source_set_timer(ticker, dispatch_walltime(NULL, 0), 2 * NSEC_PER_MSEC, NSEC_PER_MSEC);
	dispatch_source_set_event_handler(ticker, ^{
		CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
		if (gStickerAnswerLastTick > 0) {
			double gap = (now - gStickerAnswerLastTick) * 1000.0;
			if (gap > gStickerAnswerMaxGapMs)
				gStickerAnswerMaxGapMs = gap;
		}
		gStickerAnswerLastTick = now;
	});
	dispatch_resume(ticker);

	__block BOOL delivered = NO;
	__block BOOL deliveredOnMain = NO;
	__block CFAbsoluteTime deliveredAt = 0;
	__block TDStickerSets *deliveredSets = nil;
	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	TDDeliverAnswer(answer, [TGStickerAnswerProbe class], ^(id result, TDError *error) {
		deliveredOnMain = [NSThread isMainThread];
		deliveredAt = CFAbsoluteTimeGetCurrent();
		deliveredSets = result;
		delivered = YES;
	});

	TGTestExpectTrue(&outcome, delivered == NO, "a large answer is not delivered before the call returns");
	TGTestExpectTrue(&outcome, TGStickerAnswerWait(^BOOL{ return delivered; }), "the large answer is delivered");
	dispatch_source_cancel(ticker);
	fprintf(stdout, "       STICKER_ANSWER_DELIVER_MS %.2f\n", (deliveredAt - started) * 1000.0);
	fprintf(stdout, "       STICKER_ANSWER_MAIN_MAX_GAP_MS %.2f\n", gStickerAnswerMaxGapMs);
	TGTestExpectTrue(&outcome, gStickerAnswerProbeDecodedOnMain == NO,
		"the large stickerSets answer is decoded off the main thread");
	TGTestExpectTrue(&outcome, deliveredOnMain, "the typed large answer is delivered on the main thread");
	TGTestExpectEqualInteger(&outcome, deliveredSets.sets.count, TGStickerAnswerSetCount,
		"the delivery carries the typed sticker sets");

	return outcome;
}

TGTestOutcome TGStickerAnswerDecodeTestLargeAnswersKeepOrderAndErrors(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *first = TDFixtureJSON(@"stickerSets", @{ @"total_count" : @1, @"sets" : @[] });
	NSDictionary *failure = TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"Bad Request" });
	NSDictionary *last = TDFixtureJSON(@"stickerSets", @{ @"total_count" : @2, @"sets" : @[] });

	NSMutableArray *names = [NSMutableArray array];
	TDDeliverAnswer(first, [TDStickerSets class], ^(id result, TDError *error) {
		[names addObject:error ? @"error" : [(TDStickerSets *)result totalCount] == 1 ? @"first" : @"wrong"];
	});
	TDDeliverAnswer(failure, [TDStickerSets class], ^(id result, TDError *error) {
		[names addObject:error.code == 400 && [error.message isEqualToString:@"Bad Request"] ? @"error" : @"wrong"];
	});
	TDDeliverAnswer(last, [TDStickerSets class], ^(id result, TDError *error) {
		[names addObject:error ? @"error" : [(TDStickerSets *)result totalCount] == 2 ? @"last" : @"wrong"];
	});

	TGTestExpectTrue(&outcome, TGStickerAnswerWait(^BOOL{ return names.count == 3; }),
		"every answer is delivered");
	NSArray *expected = @[@"first", @"error", @"last"];
	TGTestExpectTrue(&outcome, [names isEqualToArray:expected],
		"large answers keep arrival order and an error keeps its code and message");

	return outcome;
}
