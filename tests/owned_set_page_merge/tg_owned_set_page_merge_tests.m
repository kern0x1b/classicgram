#import "tg_owned_set_page_merge_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Stickers/TGOwnedSetPageMerge.h"
#import "TDLib.h"

static TDStickerSetInfo *TGOwnedSetPageMergeTestSet(int64_t identifier, NSString *title) {
	return [TDStickerSetInfo objectWithJSON:TDFixtureJSON(@"stickerSetInfo", @{
		@"id" : @(identifier),
		@"title" : title})];
}

TGTestOutcome TGOwnedSetPageMergeTestAppendsAndDeduplicates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *first = @[ TGOwnedSetPageMergeTestSet(1101, @"Cats"), TGOwnedSetPageMergeTestSet(1102, @"Dogs") ];
	NSArray *second = @[ TGOwnedSetPageMergeTestSet(1103, @"Birds") ];
	NSArray *merged = TGOwnedSetsWithPageAppended(first, second);

	TGTestExpectTrue(&outcome, merged.count == 3,
			"the next page of owned sets is appended to the ones already listed");
	TGTestExpectTrue(&outcome, [((TDStickerSetInfo *)merged[2]).title isEqualToString:@"Birds"],
		"the newly loaded set lands at the end, in server order");
	TGTestExpectTrue(&outcome,
		TGOwnedSetsWithPageAppended(first, @[ TGOwnedSetPageMergeTestSet(1102, @"Dogs") ]) == nil,
		"a page that only repeats the cursor set ends the paging");
	TGTestExpectTrue(&outcome, TGOwnedSetsWithPageAppended(first, @[]) == nil,
			"so does an empty page");
	TGTestExpectTrue(&outcome, TGOwnedSetsWithPageAppended(nil, second).count == 1,
			"the first page is accepted into an empty list");

	return outcome;
}
