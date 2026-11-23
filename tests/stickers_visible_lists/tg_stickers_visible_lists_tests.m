#import "tg_stickers_visible_lists_tests.h"
#import "../../src/Screens/Stickers/TGStickersVisibleLists.h"
#import "../../src/Screens/Stickers/TGStickersViewController.h"

#import <Foundation/Foundation.h>

TGTestOutcome TGStickersVisibleListsTestRootShowsSettingsPagesAndSets(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSUInteger expected = TGStickersVisibleListSettings | TGStickersVisibleListPages | TGStickersVisibleListSets;
	TGTestExpectTrue(&outcome, TGStickersVisibleLists(TGStickersPageRoot, NO) == expected,
			"the root page draws the settings, page and installed-set sections and must not build any other list");

	return outcome;
}

TGTestOutcome TGStickersVisibleListsTestRootSearchShowsOnlySearchSets(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGStickersVisibleLists(TGStickersPageRoot, YES) == TGStickersVisibleListSearchSets,
			"search on the root replaces every other section with the search-results list");

	return outcome;
}

TGTestOutcome TGStickersVisibleListsTestTrendingPageShowsOnlyTrend(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGStickersVisibleLists(TGStickersPageTrending, NO) == TGStickersVisibleListTrend,
			"the sticker trending page only draws the trend list");
	TGTestExpectTrue(&outcome, TGStickersVisibleLists(kStickersPageEmojiTrending, YES) == TGStickersVisibleListTrend,
			"the emoji trending page also draws only the trend list, even while searching");

	return outcome;
}

TGTestOutcome TGStickersVisibleListsTestArchivePagesShowOnlyArchive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGStickersVisibleLists(TGStickersPageArchived, NO) == TGStickersVisibleListArchive,
			"the archived-sticker page only draws the archive list");
	TGTestExpectTrue(&outcome, TGStickersVisibleLists(kStickersPageEmojiArchived, NO) == TGStickersVisibleListArchive,
			"the archived-emoji page only draws the archive list");
	TGTestExpectTrue(&outcome, TGStickersVisibleLists(kStickersPageMasksArchived, NO) == TGStickersVisibleListArchive,
			"the archived-masks page only draws the archive list");

	return outcome;
}

TGTestOutcome TGStickersVisibleListsTestGridPagesShowOnlyTiles(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSInteger gridPages[] = { TGStickersPageFavourites, TGStickersPageSet, kStickersPageRecent,
		kStickersPagePremium, kStickersPageGreeting };
	for (NSUInteger index = 0; index < sizeof(gridPages) / sizeof(gridPages[0]); index++) {
		TGTestExpectTrue(&outcome, TGStickersVisibleLists(gridPages[index], NO) == TGStickersVisibleListTiles,
				"every grid page draws only the sticker tiles, never covers or outlines for other lists");
		TGTestExpectTrue(&outcome, TGStickersPageIsGrid(gridPages[index]),
				"the grid predicate still recognises every page with a tile section");
	}

	return outcome;
}

TGTestOutcome TGStickersVisibleListsTestTwoSectionPagesShowSubpagesAndSets(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSUInteger expected = TGStickersVisibleListSubpages | TGStickersVisibleListSets;
	TGTestExpectTrue(&outcome, TGStickersVisibleLists(kStickersPageMasks, NO) == expected,
			"the masks page draws a subpage list above its installed sets");
	TGTestExpectTrue(&outcome, TGStickersVisibleLists(kStickersPageEmoji, NO) == expected,
			"the emoji page draws a subpage list above its installed sets");

	return outcome;
}
