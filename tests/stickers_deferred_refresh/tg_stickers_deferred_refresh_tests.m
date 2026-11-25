#import "tg_stickers_deferred_refresh_tests.h"
#import "../../src/Screens/Stickers/TGDeferredRefresh.h"

#import <Foundation/Foundation.h>

static TGDeferredRefresh *TGDeferredRefreshWithQueue(NSMutableArray *queued, NSUInteger *runs) {
	return [[TGDeferredRefresh alloc] initWithSchedule:^(dispatch_block_t work) {
		[queued addObject:[work copy]];
	} action:^{
		(*runs)++;
	}];
}

static void TGDeferredRefreshRunQueued(NSMutableArray *queued) {
	NSArray *work = [queued copy];
	[queued removeAllObjects];
	for (dispatch_block_t block in work)
		block();
}

TGTestOutcome TGDeferredRefreshTestBurstOfRequestsRunsOneAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableArray *queued = [NSMutableArray array];
	NSUInteger runs = 0;
	TGDeferredRefresh *refresh = TGDeferredRefreshWithQueue(queued, &runs);

	for (NSInteger index = 0; index < 7; index++)
		[refresh request];

	TGTestExpectEqualInteger(&outcome, queued.count, 1, "a burst of requests schedules one piece of work");
	TGTestExpectEqualInteger(&outcome, runs, 0, "nothing runs before the scheduled work does");
	TGDeferredRefreshRunQueued(queued);
	TGTestExpectEqualInteger(&outcome, runs, 1, "the burst ends in exactly one refresh");

	return outcome;
}

TGTestOutcome TGDeferredRefreshTestRequestAfterRunSchedulesAgain(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableArray *queued = [NSMutableArray array];
	NSUInteger runs = 0;
	TGDeferredRefresh *refresh = TGDeferredRefreshWithQueue(queued, &runs);

	[refresh request];
	TGDeferredRefreshRunQueued(queued);
	[refresh request];
	TGTestExpectEqualInteger(&outcome, queued.count, 1, "a later answer schedules its own refresh");
	TGDeferredRefreshRunQueued(queued);
	TGTestExpectEqualInteger(&outcome, runs, 2, "the later answer is drawn too");

	return outcome;
}

TGTestOutcome TGDeferredRefreshTestCancelDropsThePendingAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableArray *queued = [NSMutableArray array];
	NSUInteger runs = 0;
	TGDeferredRefresh *refresh = TGDeferredRefreshWithQueue(queued, &runs);

	[refresh request];
	[refresh cancel];
	TGDeferredRefreshRunQueued(queued);
	TGTestExpectEqualInteger(&outcome, runs, 0, "an immediate refresh makes the pending one redundant");
	[refresh request];
	TGTestExpectEqualInteger(&outcome, queued.count, 1, "a request after a cancel is scheduled");
	TGDeferredRefreshRunQueued(queued);
	TGTestExpectEqualInteger(&outcome, runs, 1, "and runs");

	return outcome;
}
