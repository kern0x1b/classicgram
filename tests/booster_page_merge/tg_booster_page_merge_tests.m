#import "tg_booster_page_merge_tests.h"
#import "../../src/Screens/Profile/TGBoosterPageMerge.h"
#import "../../src/Model/TGBoost.h"

static TGBoost *TGBoosterPageMergeTestBooster(NSString *identifier) {
	return [[TGBoost alloc] initWithIdentifier:identifier count:1 source:nil name:nil];
}

TGTestOutcome TGBoosterPageMergeTestAppendsTheNextPage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *first = @[ TGBoosterPageMergeTestBooster(@"a"), TGBoosterPageMergeTestBooster(@"b") ];
	NSArray *second = @[ TGBoosterPageMergeTestBooster(@"c"), TGBoosterPageMergeTestBooster(@"d") ];
	NSArray *merged = TGBoostersWithPageAppended(first, second);

	TGTestExpectTrue(&outcome, merged.count == 4,
			"the second page joins the first");
	TGTestExpectTrue(&outcome,
			[((TGBoost *)merged[0]).identifier isEqualToString:@"a"] && [((TGBoost *)merged[3]).identifier isEqualToString:@"d"],
			"the pages keep the order the server sent them in");

	NSArray *overlapping = @[ TGBoosterPageMergeTestBooster(@"b"), TGBoosterPageMergeTestBooster(@"e") ];
	NSArray *deduped = TGBoostersWithPageAppended(first, overlapping);
	TGTestExpectTrue(&outcome, deduped.count == 3,
			"a page that repeats a booster adds only what is new");
	TGTestExpectTrue(&outcome, [((TGBoost *)deduped[2]).identifier isEqualToString:@"e"],
			"the new booster lands at the end");

	NSArray *unkeyed = @[ TGBoosterPageMergeTestBooster(@"") ];
	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, unkeyed).count == 3,
			"a booster the server sent without an id is kept rather than dropped");

	return outcome;
}

TGTestOutcome TGBoosterPageMergeTestRefusesPagesThatAddNothing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *first = @[ TGBoosterPageMergeTestBooster(@"a") ];

	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, @[]) == nil,
			"an empty page means the list has reached its end");
	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, nil) == nil,
			"so does a missing page");
	TGTestExpectTrue(&outcome, TGBoostersWithPageAppended(first, @[ TGBoosterPageMergeTestBooster(@"a") ]) == nil,
			"a page that only repeats what is shown means the same");
	TGTestExpectTrue(&outcome,
			TGBoostersWithPageAppended(nil, @[ TGBoosterPageMergeTestBooster(@"a") ]).count == 1,
			"the first page is accepted into an empty list");

	return outcome;
}
