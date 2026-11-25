#import "tg_update_inbox_queue_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TGUpdateDecode.h"
#import "TGUpdateInbox.h"
#import <objc/runtime.h>

static NSDictionary *TGInboxQueueUpdate(int64_t chatId) {
	return TDFixtureJSON(@"updateChatOnlineMemberCount", @{
		@"chat_id" : @(chatId),
		@"online_member_count" : @(chatId + 1),
	});
}

TGTestOutcome TGUpdateInboxQueueTestEnqueuedItemsKeepOrderAndPreparedTypedUpdates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGUpdateInbox *inbox = [[TGUpdateInbox alloc] init];
	NSMutableArray<NSDictionary *> *updates = [NSMutableArray array];
	TDUpdateKind expectedKind = TDUpdateKindForTypeName(@"updateChatOnlineMemberCount");

	for (NSInteger index = 0; index < 3; index++) {
		NSDictionary *update = TGInboxQueueUpdate(100 + index);
		[updates addObject:update];
		NSInteger depth = -1;
		BOOL schedule = [inbox enqueue:update depth:&depth];
		TGTestExpectTrue(&outcome, schedule == (index == 0), "only the first enqueue asks for a drain");
		TGTestExpectEqualInteger(&outcome, depth, index + 1, "depth counts the items waiting in the inbox");
	}

	BOOL more = YES;
	NSArray<TGInboxItem *> *batch = [inbox takeBatch:&more];
	TGTestExpectEqualInteger(&outcome, batch.count, 3, "the batch holds every enqueued item");
	TGTestExpectTrue(&outcome, !more, "taking the whole queue leaves nothing more");

	for (NSInteger index = 0; index < batch.count && index < updates.count; index++) {
		TGInboxItem *item = batch[index];
		TGTestExpectTrue(&outcome, [item.raw isEqualToDictionary:updates[index]],
			"items come out in enqueue order");
		TGTestExpectTrue(&outcome, item.prepared, "the typed update was prepared on enqueue");
		TGTestExpectTrue(&outcome, item.typed != nil && item.typed.kind == expectedKind,
			"the prepared update has the enqueued update kind");
		TGTestExpectEqualLongLong(&outcome, [item.typed.jsonRepresentation[@"chat_id"] longLongValue], 100 + index,
			"the prepared update carries the enqueued fields");
	}

	return outcome;
}

TGTestOutcome TGUpdateInboxQueueTestOnlyFirstEnqueueSchedulesUntilDrainedEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGUpdateInbox *inbox = [[TGUpdateInbox alloc] init];
	NSInteger depth = -1;

	TGTestExpectTrue(&outcome, [inbox enqueue:TGInboxQueueUpdate(1) depth:&depth],
		"the first item schedules a drain");
	TGTestExpectTrue(&outcome, ![inbox enqueue:TGInboxQueueUpdate(2) depth:&depth],
		"a second item does not schedule another drain");

	BOOL more = YES;
	TGTestExpectEqualInteger(&outcome, [inbox takeBatch:&more].count, 2, "the drain takes both items");
	TGTestExpectTrue(&outcome, !more, "the queue is empty after the drain");
	TGTestExpectTrue(&outcome, [inbox enqueue:TGInboxQueueUpdate(3) depth:&depth],
		"draining the queue empty lets the next enqueue schedule a drain");
	TGTestExpectEqualInteger(&outcome, depth, 1, "the next enqueue starts a fresh depth count");

	return outcome;
}

TGTestOutcome TGUpdateInboxQueueTestBatchLimitAndMoreFlag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGUpdateInboxBatchLimit, 48, "a drain takes at most 48 items");
	TGTestExpectEqualInteger(&outcome, TGUpdateInboxHighWater, 512, "back pressure starts at depth 512");

	TGUpdateInbox *inbox = [[TGUpdateInbox alloc] init];
	NSInteger total = TGUpdateInboxBatchLimit + 2;
	NSInteger depth = -1;
	for (NSInteger index = 0; index < total; index++) {
		BOOL schedule = [inbox enqueue:TGInboxQueueUpdate(300 + index) depth:&depth];
		TGTestExpectTrue(&outcome, schedule == (index == 0),
			"only the first of many enqueues asks for a drain");
	}

	BOOL more = NO;
	NSArray<TGInboxItem *> *first = [inbox takeBatch:&more];
	TGTestExpectEqualInteger(&outcome, first.count, TGUpdateInboxBatchLimit, "the first batch stops at the limit");
	TGTestExpectTrue(&outcome, more, "a full batch reports more items waiting");
	TGTestExpectEqualLongLong(&outcome, [first[0].raw[@"chat_id"] longLongValue], 300,
		"the first batch starts with the oldest item");
	TGTestExpectEqualLongLong(&outcome, [((TGInboxItem *)first.lastObject).raw[@"chat_id"] longLongValue],
		300 + TGUpdateInboxBatchLimit - 1, "the first batch ends at the limit");

	TGTestExpectTrue(&outcome, ![inbox enqueue:TGInboxQueueUpdate(999) depth:&depth],
		"an enqueue behind a pending batch does not schedule another drain");
	NSArray<TGInboxItem *> *second = [inbox takeBatch:&more];
	TGTestExpectEqualInteger(&outcome, second.count, 3, "the second batch takes the remainder and the new item");
	TGTestExpectTrue(&outcome, !more, "the queue is empty after the remainder");
	TGTestExpectEqualLongLong(&outcome, [second[0].raw[@"chat_id"] longLongValue], 300 + TGUpdateInboxBatchLimit,
		"the remainder keeps enqueue order");
	TGTestExpectEqualLongLong(&outcome, [second[2].raw[@"chat_id"] longLongValue], 999,
		"the item enqueued behind the batch comes last");
	TGTestExpectTrue(&outcome, [inbox enqueue:TGInboxQueueUpdate(1000) depth:&depth],
		"the next enqueue schedules a drain once the queue is empty again");
	TGTestExpectTrue(&outcome, [inbox takeBatch:&more].count == 1 && !more, "the final item drains alone");

	return outcome;
}

TGTestOutcome TGUpdateInboxQueueTestDepthTracksPendingItems(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGUpdateInbox *inbox = [[TGUpdateInbox alloc] init];
	NSInteger depth = -1;

	[inbox enqueue:TGInboxQueueUpdate(1) depth:&depth];
	TGTestExpectEqualInteger(&outcome, depth, 1, "depth is one after one enqueue");
	[inbox enqueue:TGInboxQueueUpdate(2) depth:&depth];
	TGTestExpectEqualInteger(&outcome, depth, 2, "depth counts every waiting item");

	BOOL more = YES;
	[inbox takeBatch:&more];
	[inbox enqueue:TGInboxQueueUpdate(3) depth:&depth];
	TGTestExpectEqualInteger(&outcome, depth, 1, "depth restarts after a full take");

	for (NSInteger index = 0; index < TGUpdateInboxBatchLimit + 1; index++)
		[inbox enqueue:TGInboxQueueUpdate(400 + index) depth:&depth];
	TGTestExpectEqualInteger(&outcome, depth, TGUpdateInboxBatchLimit + 2,
		"depth counts the new items on top of the drained queue");

	more = NO;
	[inbox takeBatch:&more];
	TGTestExpectTrue(&outcome, more, "the partial take leaves items behind");
	[inbox enqueue:TGInboxQueueUpdate(500) depth:&depth];
	TGTestExpectEqualInteger(&outcome, depth, 3, "depth counts leftovers plus the newly enqueued item");

	[inbox takeBatch:&more];
	[inbox takeBatch:&more];
	[inbox enqueue:TGInboxQueueUpdate(501) depth:&depth];
	TGTestExpectEqualInteger(&outcome, depth, 1, "depth starts fresh once the queue is empty again");

	return outcome;
}

TGTestOutcome TGUpdateInboxQueueTestClearPathsDifferInSchedulingReset(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGUpdateInbox *inbox = [[TGUpdateInbox alloc] init];
	NSInteger depth = -1;

	TGTestExpectTrue(&outcome, [inbox enqueue:TGInboxQueueUpdate(1) depth:&depth],
		"the account switch path starts with a scheduled drain");
	TGTestExpectTrue(&outcome, ![inbox enqueue:TGInboxQueueUpdate(2) depth:&depth],
		"a second item does not schedule another drain");
	[inbox clear];
	TGTestExpectTrue(&outcome, ![inbox enqueue:TGInboxQueueUpdate(3) depth:&depth],
		"clearing for an account switch leaves the drain scheduled");
	TGTestExpectEqualInteger(&outcome, depth, 1, "clearing for an account switch removes the queued items");

	BOOL more = YES;
	NSArray<TGInboxItem *> *batch = [inbox takeBatch:&more];
	TGTestExpectEqualInteger(&outcome, batch.count, 1, "only the item enqueued after the clear is queued");
	TGTestExpectTrue(&outcome, !more, "the queue is empty after the drain");
	TGTestExpectTrue(&outcome, [inbox enqueue:TGInboxQueueUpdate(4) depth:&depth],
		"an empty take resets scheduling for the next enqueue");

	[inbox enqueue:TGInboxQueueUpdate(5) depth:&depth];
	[inbox clearAndResetScheduling];
	TGTestExpectTrue(&outcome, [inbox enqueue:TGInboxQueueUpdate(6) depth:&depth],
		"tearing down the client resets the scheduled flag");
	TGTestExpectEqualInteger(&outcome, depth, 1, "tearing down the client removes the queued items");
	[inbox takeBatch:&more];
	TGTestExpectEqualInteger(&outcome, [inbox takeBatch:&more].count, 0, "no items remain after the teardown clear");

	return outcome;
}

static char kTGInboxQueueProbeKey;

@interface TGInboxQueueProbe : NSObject
@property (nonatomic, copy) void (^onDealloc)(void);
@end

@implementation TGInboxQueueProbe

- (void)dealloc {
	if (_onDealloc)
		_onDealloc();
}

@end

TGTestOutcome TGUpdateInboxQueueTestDiscardedBatchIsFreedOffTheMainThread(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGUpdateInbox *inbox = [[TGUpdateInbox alloc] init];
	__block BOOL freed = NO;
	__block BOOL freedOnMain = YES;
	NSMutableArray<TGInboxItem *> *batch = nil;

	@autoreleasepool {
		NSMutableDictionary *update = [TGInboxQueueUpdate(1) mutableCopy];
		TGInboxQueueProbe *probe = [[TGInboxQueueProbe alloc] init];
		probe.onDealloc = ^{
			freedOnMain = [NSThread isMainThread];
			freed = YES;
		};
		objc_setAssociatedObject(update, &kTGInboxQueueProbeKey, probe, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
		NSInteger depth = 0;
		[inbox enqueue:update depth:&depth];
		BOOL more = NO;
		batch = [inbox takeBatch:&more];
	}

	@autoreleasepool {
		[inbox discardBatch:batch];
		batch = nil;
	}
	NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:2.0];
	while (!freed && [limit timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];

	TGTestExpectTrue(&outcome, freed, "the handled updates are released");
	TGTestExpectTrue(&outcome, !freedOnMain, "releasing a large update must not run on the main thread");

	return outcome;
}

TGTestOutcome TGUpdateInboxQueueTestWaitingUpdatesAreTakenBeforeTheDrainIsAsked(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGUpdateInbox *inbox = [[TGUpdateInbox alloc] init];
	NSInteger depth = -1;
	__block NSInteger asked = 0;
	__block NSInteger waiting = 3;
	NSDictionary * (^following)(void) = ^NSDictionary * {
		asked++;
		return asked <= waiting ? TGInboxQueueUpdate(asked) : nil;
	};

	BOOL schedule = [inbox enqueue:TGInboxQueueUpdate(0) following:following depth:&depth];
	TGTestExpectTrue(&outcome, schedule, "the burst asks for one drain, after it is collected");
	TGTestExpectEqualInteger(&outcome, depth, 4, "every update already waiting is in that drain");
	TGTestExpectEqualInteger(&outcome, asked, 4, "the source is asked until it has nothing");
	TGTestExpectTrue(&outcome, ![inbox enqueue:TGInboxQueueUpdate(9) following:^NSDictionary * { return nil; } depth:&depth],
		"a later burst does not ask again while the drain is pending");

	BOOL more = YES;
	NSArray<TGInboxItem *> *batch = [inbox takeBatch:&more];
	TGTestExpectEqualInteger(&outcome, batch.count, 5, "the drain takes them together");
	TGTestExpectEqualLongLong(&outcome, [batch.count > 3 ? batch[3].raw[@"chat_id"] : nil longLongValue], 3,
		"in the order they arrived");

	asked = 0;
	waiting = 100;
	[inbox enqueue:TGInboxQueueUpdate(0) following:following depth:&depth];
	TGTestExpectEqualInteger(&outcome, depth, 101, "the burst is not cut at the size of a drain batch");

	[inbox clearAndResetScheduling];
	asked = 0;
	waiting = NSIntegerMax;
	BOOL full = [inbox enqueue:TGInboxQueueUpdate(0) following:following depth:&depth];
	TGTestExpectTrue(&outcome, full, "a source that never runs dry still gets its drain");
	TGTestExpectEqualInteger(&outcome, depth, TGUpdateInboxHighWater, "the burst ends when the inbox is full");
	TGTestExpectEqualInteger(&outcome, asked, TGUpdateInboxHighWater - 1, "and the rest stays with the source");

	return outcome;
}
