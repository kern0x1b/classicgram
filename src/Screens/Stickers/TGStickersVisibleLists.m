#import "TGStickersVisibleLists.h"
#import "TGStickersViewController.h"

const NSInteger kStickersPageMasks = 5;
const NSInteger kStickersPageEmoji = 6;
const NSInteger kStickersPageEmojiTrending = 7;
const NSInteger kStickersPageEmojiArchived = 8;
const NSInteger kStickersPageMasksArchived = 9;
const NSInteger kStickersPageRecent = 10;
const NSInteger kStickersPagePremium = 11;
const NSInteger kStickersPageGreeting = 12;

BOOL TGStickersPageIsGrid(NSInteger page) {
	return page == TGStickersPageFavourites || page == TGStickersPageSet ||
		page == kStickersPageRecent || page == kStickersPagePremium || page == kStickersPageGreeting;
}

NSUInteger TGStickersVisibleLists(NSInteger page, BOOL searching) {
	if (page == TGStickersPageRoot) {
		if (searching)
			return TGStickersVisibleListSearchSets;
		return TGStickersVisibleListSettings | TGStickersVisibleListPages | TGStickersVisibleListSets;
	}
	if (page == TGStickersPageTrending || page == kStickersPageEmojiTrending)
		return TGStickersVisibleListTrend;
	if (page == TGStickersPageArchived || page == kStickersPageEmojiArchived || page == kStickersPageMasksArchived)
		return TGStickersVisibleListArchive;
	if (TGStickersPageIsGrid(page))
		return TGStickersVisibleListTiles;
	if (page == kStickersPageMasks || page == kStickersPageEmoji)
		return TGStickersVisibleListSubpages | TGStickersVisibleListSets;
	return 0;
}
