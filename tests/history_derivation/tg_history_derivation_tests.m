#import "tg_history_derivation_tests.h"
#import "TDFixtures.h"
#import "TDMessage.h"
#import "../../src/TDLibClient/TGHistoryDerivation.h"
#import <Foundation/Foundation.h>

static TDMessage *TGHistoryDerivationTestMessage(int64_t messageId, int32_t marker) {
	return [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{
		@"id" : @(messageId),
		@"date" : @(marker)})];
}

TGTestOutcome TGHistoryDerivationTestMergeMessagesDedupsOverlappingIdsKeepingFirstArrayVersion(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *first = @[ TGHistoryDerivationTestMessage(30, 1), TGHistoryDerivationTestMessage(10, 1) ];
	NSArray *second = @[ TGHistoryDerivationTestMessage(20, 2), TGHistoryDerivationTestMessage(10, 2) ];

	NSArray<TDMessage *> *merged = TGHistoryMergeMessages(first, second);

	TGTestExpectEqualInteger(&outcome, merged.count, 3,
		"merging two arrays sharing one id must produce exactly the union of distinct ids");

	TDMessage *keptId10 = nil;
	for (TDMessage *m in merged)
		if (m.identifier == 10)
			keptId10 = m;

	TGTestExpectTrue(&outcome, keptId10 != nil, "the shared id 10 must still be present after the merge");
	TGTestExpectEqualInteger(&outcome, keptId10.date, 1,
		"when the same id appears in both arrays, the version from the first array must win, not the second");

	TGTestExpectEqualLongLong(&outcome, merged[0].identifier, 30,
		"the merged result must be sorted with the highest id first");
	TGTestExpectEqualLongLong(&outcome, merged[1].identifier, 20,
		"the merged result must be sorted descending by id");
	TGTestExpectEqualLongLong(&outcome, merged[2].identifier, 10,
		"the merged result must place the lowest id last");

	return outcome;
}

TGTestOutcome TGHistoryDerivationTestMergeMessagesUnionsNonOverlappingIds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *first = @[ TGHistoryDerivationTestMessage(5, 0), TGHistoryDerivationTestMessage(1, 0) ];
	NSArray *second = @[ TGHistoryDerivationTestMessage(3, 0), TGHistoryDerivationTestMessage(2, 0) ];

	NSArray<TDMessage *> *merged = TGHistoryMergeMessages(first, second);

	TGTestExpectEqualInteger(&outcome, merged.count, 4,
		"merging two arrays with no shared ids must keep every message from both");
	TGTestExpectEqualLongLong(&outcome, merged[0].identifier, 5,
		"the merged non-overlapping result must be sorted descending by id, highest first");
	TGTestExpectEqualLongLong(&outcome, merged[1].identifier, 3,
		"the merged non-overlapping result must be fully sorted, not just per-source-array sorted");
	TGTestExpectEqualLongLong(&outcome, merged[2].identifier, 2,
		"the merged non-overlapping result must be fully sorted, not just per-source-array sorted");
	TGTestExpectEqualLongLong(&outcome, merged[3].identifier, 1,
		"the lowest id across both arrays must end up last");

	return outcome;
}

TGTestOutcome TGHistoryDerivationTestMergeMessagesHandlesOneEmptyArray(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *first = @[ TGHistoryDerivationTestMessage(2, 0), TGHistoryDerivationTestMessage(1, 0) ];
	NSArray *second = @[];

	NSArray<TDMessage *> *merged = TGHistoryMergeMessages(first, second);

	TGTestExpectEqualInteger(&outcome, merged.count, 2,
		"merging against an empty second array must yield the first array's messages unchanged in count");
	TGTestExpectEqualLongLong(&outcome, merged[0].identifier, 2,
		"merging against an empty array must still sort the surviving messages descending by id");
	TGTestExpectEqualLongLong(&outcome, merged[1].identifier, 1,
		"merging against an empty array must still sort the surviving messages descending by id");

	NSArray<TDMessage *> *mergedReversed = TGHistoryMergeMessages(second, first);

	TGTestExpectEqualInteger(&outcome, mergedReversed.count, 2,
		"merging an empty first array against a populated second array must yield the second array's messages");

	return outcome;
}

TGTestOutcome TGHistoryDerivationTestMergeMessagesHandlesBothEmptyArrays(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TDMessage *> *merged = TGHistoryMergeMessages(@[], @[]);

	TGTestExpectTrue(&outcome, merged != nil, "merging two empty arrays must return an array, not nil");
	TGTestExpectEqualInteger(&outcome, merged.count, 0, "merging two empty arrays must return an empty array");

	return outcome;
}

TGTestOutcome TGHistoryDerivationTestOldestFirstReversesWithoutLimit(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *newestFirst = @[ TGHistoryDerivationTestMessage(30, 0), TGHistoryDerivationTestMessage(20, 0),
		TGHistoryDerivationTestMessage(10, 0) ];

	NSArray<TDMessage *> *oldestFirst = TGHistoryOldestFirst(newestFirst, 0);

	TGTestExpectEqualInteger(&outcome, oldestFirst.count, 3,
		"a limit of zero must mean no boundary limiting, only reversal");
	TGTestExpectEqualLongLong(&outcome, oldestFirst[0].identifier, 10,
		"with no limit, the oldest message must come first after reversal");
	TGTestExpectEqualLongLong(&outcome, oldestFirst[2].identifier, 30,
		"with no limit, the newest message must come last after reversal");

	return outcome;
}

TGTestOutcome TGHistoryDerivationTestOldestFirstLeavesArrayUnderLimitAlone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *newestFirst = @[ TGHistoryDerivationTestMessage(30, 0), TGHistoryDerivationTestMessage(20, 0),
		TGHistoryDerivationTestMessage(10, 0) ];

	NSArray<TDMessage *> *oldestFirst = TGHistoryOldestFirst(newestFirst, 10);

	TGTestExpectEqualInteger(&outcome, oldestFirst.count, 3,
		"a limit larger than the array must not drop any messages");
	TGTestExpectEqualLongLong(&outcome, oldestFirst[0].identifier, 10,
		"a limit larger than the array must still reverse to oldest-first order");

	return outcome;
}

TGTestOutcome TGHistoryDerivationTestOldestFirstAtExactlyTheLimit(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *newestFirst = @[ TGHistoryDerivationTestMessage(30, 0), TGHistoryDerivationTestMessage(20, 0),
		TGHistoryDerivationTestMessage(10, 0) ];

	NSArray<TDMessage *> *oldestFirst = TGHistoryOldestFirst(newestFirst, 3);

	TGTestExpectEqualInteger(&outcome, oldestFirst.count, 3,
		"a limit exactly equal to the array's count must keep every message, not drop the boundary one");
	TGTestExpectEqualLongLong(&outcome, oldestFirst[0].identifier, 10,
		"at exactly the limit, the oldest message must still be first after reversal");
	TGTestExpectEqualLongLong(&outcome, oldestFirst[2].identifier, 30,
		"at exactly the limit, the newest message must still be last after reversal");

	return outcome;
}

TGTestOutcome TGHistoryDerivationTestOldestFirstPastTheLimit(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *newestFirst = @[ TGHistoryDerivationTestMessage(50, 0), TGHistoryDerivationTestMessage(40, 0),
		TGHistoryDerivationTestMessage(30, 0), TGHistoryDerivationTestMessage(20, 0),
		TGHistoryDerivationTestMessage(10, 0) ];

	NSArray<TDMessage *> *oldestFirst = TGHistoryOldestFirst(newestFirst, 2);

	TGTestExpectEqualInteger(&outcome, oldestFirst.count, 2,
		"a limit smaller than the array must slice down to that many messages before reversing");
	TGTestExpectEqualLongLong(&outcome, oldestFirst[0].identifier, 40,
		"slicing keeps the first `limit` newest-first entries, so after reversal the second-newest message must be first");
	TGTestExpectEqualLongLong(&outcome, oldestFirst[1].identifier, 50,
		"slicing keeps the first `limit` newest-first entries, so after reversal the newest message must be last");

	NSArray<TDMessage *> *oldestFirstOne = TGHistoryOldestFirst(newestFirst, 1);

	TGTestExpectEqualInteger(&outcome, oldestFirstOne.count, 1,
		"a limit of one must slice down to a single, newest message");
	TGTestExpectEqualLongLong(&outcome, oldestFirstOne[0].identifier, 50,
		"a limit of one keeps only the newest message from a newest-first array");

	return outcome;
}
