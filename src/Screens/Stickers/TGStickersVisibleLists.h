#import <Foundation/Foundation.h>

typedef NS_OPTIONS(NSUInteger, TGStickersVisibleList) {
	TGStickersVisibleListSettings = 1 << 0,
	TGStickersVisibleListPages = 1 << 1,
	TGStickersVisibleListSets = 1 << 2,
	TGStickersVisibleListSearchSets = 1 << 3,
	TGStickersVisibleListSubpages = 1 << 4,
	TGStickersVisibleListArchive = 1 << 5,
	TGStickersVisibleListTrend = 1 << 6,
	TGStickersVisibleListTiles = 1 << 7,
};

extern const NSInteger kStickersPageMasks;
extern const NSInteger kStickersPageEmoji;
extern const NSInteger kStickersPageEmojiTrending;
extern const NSInteger kStickersPageEmojiArchived;
extern const NSInteger kStickersPageMasksArchived;
extern const NSInteger kStickersPageRecent;
extern const NSInteger kStickersPagePremium;
extern const NSInteger kStickersPageGreeting;

NSUInteger TGStickersVisibleLists(NSInteger page, BOOL searching);
BOOL TGStickersPageIsGrid(NSInteger page);
