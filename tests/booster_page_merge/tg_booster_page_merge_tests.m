#import "tg_booster_page_merge_tests.h"
#import "../../src/Screens/Profile/TGBoosterPageMerge.h"
#import "../../src/TDLibClient/TGBoost.h"

static TGBoost *TGBoosterPageMergeBooster(NSString *identifier) {
	return [TGBoost boostWithIdentifier:identifier
								  count:1
								 source:TGBoostSourcePremium
								 userId:0
								   name:@""
							isUnclaimed:NO];
}

static NSArray<TGBoost *> *TGBoosterPageMergeBoosters(NSArray<NSString *> *identifiers) {
	NSMutableArray<TGBoost *> *boosters = [NSMutableArray array];
	for (NSString *identifier in identifiers)
		[boosters addObject:TGBoosterPageMergeBooster(identifier)];
	return boosters;
}

TGTestOutcome TGBoosterPageMergeTestAppendsTheNextPage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGBoost *> *first = TGBoosterPageMergeBoosters(@[ @"a", @"b" ]);
	NSArray<TGBoost *> *second = TGBoosterPageMergeBoosters(@[ @"c", @"d" ]);
	NSArray<TGBoost *> *merged = TGBoostersWithPageAppended(first, second);

	TGTestExpectTrue(&outcome, merged.count == 4,
			"the second page joins the first");
	TGTestExpectTrue(&outcome,
			[merged[0].identifier isEqualToString:@"a"] && [merged[3].identifier isEqualToString:@"d"],
			"the pages keep the order the server sent them in");

	NSArray<TGBoost *> *overlapping = TGBoosterPageMergeBoosters(@[ @"b", @"e" ]);
	NSArray<TGBoost *> *deduped = TGBoostersWithPageAppended(first, overlapping);
	TGTestExpectTrue(&outcome, deduped.count == 3,
			"a page that repeats a booster adds only what is new");
	TGTestExpectTrue(&outcome, [deduped[2].identifier isEqualToString:@"e"],
			"the new booster lands at the end");

	NSArray<TGBoost *> *unkeyed = TGBoosterPageMergeBoosters(@[ @"" ]);
	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, unkeyed).count == 3,
			"a booster the server sent without an id is kept rather than dropped");

	return outcome;
}

TGTestOutcome TGBoosterPageMergeTestRefusesPagesThatAddNothing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGBoost *> *first = TGBoosterPageMergeBoosters(@[ @"a" ]);

	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, @[]) == nil,
			"an empty page means the list has reached its end");
	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, nil) == nil,
			"so does a missing page");
	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, TGBoosterPageMergeBoosters(@[ @"a" ])) == nil,
			"a page that only repeats what is shown means the same");
	TGTestExpectTrue(&outcome,
			TGBoostersWithPageAppended(nil, TGBoosterPageMergeBoosters(@[ @"a" ])).count == 1,
			"the first page is accepted into an empty list");

	return outcome;
}
