#import <UIKit/UIKit.h>
#import "TGStickersViewController.h"
#import "TGStickerCoverSource.h"
#import "TGActionSheet.h"
#import "TGStickerCatalogService.h"
@class TDStickerType;
@class TGInstalledStickerSetsDidChangePayload;
@class TGTrendingStickerSetsDidChangePayload;
@class TGWebPCoverLoader;

@class TGStickersListBridge;
@class TDSticker;
@class TDStickerSet;
@class TDStickerSetInfo;

extern const CGFloat kSetRowHeight;
extern const CGFloat kCoverSide;

extern const CGFloat kTileSide;
extern const CGFloat kTileGap;
extern const CGFloat kTileInset;
extern const CGFloat kGridRowHeight;

extern const CGFloat kTrendRowHeight;
extern const CGFloat kTrendCoverSide;

extern const NSInteger kArchivedPageSize;
extern const NSInteger kTrendingPageSize;

extern const NSUInteger kCoverCacheLimit;
extern const NSUInteger kCoverCacheByteLimit;

extern const NSInteger kStickersPageMasks;
extern const NSInteger kStickersPageEmoji;
extern const NSInteger kStickersPageEmojiTrending;
extern const NSInteger kStickersPageEmojiArchived;
extern const NSInteger kStickersPageMasksArchived;
extern const NSInteger kStickersPageRecent;
extern const NSInteger kStickersPagePremium;
extern const NSInteger kStickersPageGreeting;

extern const NSInteger kSearchLimit;
extern const NSInteger kPremiumLimit;

NSString *TGStickersSuggestModeName(TGStickerSuggestMode mode);
BOOL TGStickersPageIsGrid(NSInteger page);
NSString *TGStickersCacheKey(long long fileId, CGFloat side);

@interface TGStickersViewController ()

@property (nonatomic, strong) TGStickersListBridge *list;

@property (nonatomic, strong) NSMutableArray *sets;
@property (nonatomic, strong) NSArray *stickers;
@property (nonatomic, strong) NSMutableDictionary *covers;
@property (nonatomic, strong) NSMutableArray *coverOrder;
@property (nonatomic, assign) NSUInteger coverBytes;
@property (nonatomic, strong) NSMutableSet *coversInFlight;
@property (nonatomic, strong) TGWebPCoverLoader *coverLoader;
@property (nonatomic, assign) BOOL coverRedrawScheduled;
@property (nonatomic, assign) NSInteger gridColumnCount;
@property (nonatomic, strong) NSArray *orderBeforeEdit;
@property (nonatomic, copy) void (^setStateChanged)(BOOL installed);

@property (nonatomic, assign) NSInteger favouriteCount;
@property (nonatomic, assign) NSInteger archivedCount;
@property (nonatomic, assign) NSInteger trendingNewCount;
@property (nonatomic, assign) NSInteger totalRemote;
@property (nonatomic, assign) NSInteger trendingOffset;
@property (nonatomic, assign) NSInteger maskCount;
@property (nonatomic, assign) NSInteger recentCount;
@property (nonatomic, assign) NSInteger emojiSetCount;
@property (nonatomic, assign) NSInteger subpageTrendingCount;
@property (nonatomic, strong) NSSet *archivedIdsBeforeInstall;

@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, strong) NSNumber *installedOverride;
@property (nonatomic, assign) BOOL setRequestPending;
@property (nonatomic, strong) NSMutableSet *pendingInstallIds;

@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, strong) TDStickerSetInfo *actionSheetSet;
@property (nonatomic, strong) TDSticker *actionSheetSticker;

@property (nonatomic, strong) NSString *searchText;
@property (nonatomic, strong) NSMutableArray *setsBeforeSearch;
@property (nonatomic, assign) BOOL searching;
@property (nonatomic, assign) BOOL searchFailed;
@property (nonatomic, strong) id stickerSetsObserverToken;
@property (nonatomic, strong) id trendingStickerSetsObserverToken;
@property (nonatomic, strong) id favoriteStickersObserverToken;
@property (nonatomic, strong) id recentStickersObserverToken;

@end

@interface TGStickersViewController (Pages)
- (BOOL)isMaskPage;
- (BOOL)isEmojiListPage;
- (BOOL)isTwoSectionListPage;
- (BOOL)isTrendingPage;
- (BOOL)isArchivePage;
- (BOOL)isReorderPage;
- (BOOL)isFavouritesOrRecentPage;
- (BOOL)showsSearchBar;
- (NSString *)pageTitle;
- (BOOL)currentSetInstalled;
- (BOOL)currentSetIsEditable;
- (NSInteger)setStickerCount;
- (NSString *)archiveCheckStickerType;
- (TGStickersPage)archivedPageForStickerType:(NSString *)stickerType;
- (void)fetchArchivedSnapshotOfType:(NSString *)stickerType
						  completion:(void (^)(NSArray *sets, NSInteger totalCount, TDError *error))completion;
- (void)captureArchivedSnapshot;
- (void)checkAutoArchivedSets;
- (BOOL)stickerTypeMatchesTrendingDisplay:(TDStickerType *)stickerType;
- (BOOL)installedStickerSetsChangeAffectsThisPage:(TDStickerType *)stickerType;
- (void)installedStickerSetsChanged:(TGInstalledStickerSetsDidChangePayload *)payload;
- (BOOL)trendingStickerSetsChangeAffectsThisPage:(TDStickerType *)stickerType;
- (void)trendingStickerSetsChanged:(TGTrendingStickerSetsDidChangePayload *)payload;
- (void)favoriteStickersChanged;
- (void)recentStickersChanged;
@end

@interface TGStickersViewController (Loading)
- (void)reload;
- (void)fetchArchivedFromSetId:(int64_t)offsetSetId completion:(void (^)(NSArray *sets, NSInteger totalCount, TDError *error))completion;
- (void)fetchTrendingFromOffset:(NSInteger)offset completion:(void (^)(NSArray *sets, NSInteger totalCount, TDError *error))completion;
- (void)reloadEmojiSets;
- (void)reloadRecent;
- (void)reloadPremium;
- (void)reloadGreeting;
- (void)reloadRoot;
- (void)reloadMasks;
- (void)reloadTrending;
- (void)loadMoreTrending;
- (void)markShownSetsViewed;
- (void)markSetsViewed:(NSArray *)sets;
- (void)reloadArchived;
- (void)loadMoreArchived;
- (void)reloadFavourites;
- (void)reloadSet;
- (void)flushCovers;
- (void)coverLoaded;
- (NSUInteger)byteCostOfImage:(UIImage *)image;
- (void)storeCover:(UIImage *)image forKey:(NSString *)key;
- (UIImage *)scale:(UIImage *)image toSide:(CGFloat)side;
- (UIImage *)imageForFileId:(long long)fileId side:(CGFloat)side;
- (UIImage *)thumbnailForFileId:(long long)thumbId uniqueId:(NSString *)uniqueId side:(CGFloat)side;
- (UIImage *)imageForSource:(TGStickerCoverSource *)source side:(CGFloat)side;
- (UIImage *)renderOutlinePaths:(NSArray *)paths width:(CGFloat)width height:(CGFloat)height side:(CGFloat)side;
- (UIImage *)outlineForSticker:(TDSticker *)sticker side:(CGFloat)side;
- (UIImage *)coverForSet:(TDStickerSetInfo *)set;
- (UIImage *)initialsCoverForSet:(TDStickerSetInfo *)set;
- (NSInteger)gridColumns;
@end

@interface TGStickersViewController (Uigen)
- (void)applyModels;
@end

@interface TGStickersViewController (Actions)
- (void)presentSheetWithTitle:(NSString *)title actions:(NSArray *)actions;
- (void)performAction:(NSString *)action;
- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message;
- (void)copyLinkForSetWithId:(int64_t)identifier;
- (void)shareLinkForSetWithId:(int64_t)identifier;
- (void)setCurrentStickerFavourite:(BOOL)favourite;
- (void)removeCurrentRecent;
- (void)applySuggestMode:(TGStickerSuggestMode)mode;
- (void)presentSuggestModeSheet;
- (void)loopAnimatedChanged:(BOOL)on;
- (void)largeEmojiChanged:(BOOL)on;
- (void)archiveSet:(TDStickerSetInfo *)set;
- (void)uninstallSet:(TDStickerSetInfo *)set;
- (void)installSet:(TDStickerSetInfo *)set;
- (void)removeArchivedRow:(NSInteger)row;
- (void)restoreArchivedSet:(TDStickerSetInfo *)set;
- (void)applyCurrentSetInstalled:(BOOL)installed;
- (void)toggleCurrentSet;
- (void)shareCurrentSet;
- (void)editCurrentSet;
- (void)presentSetSheetAtIndex:(NSInteger)index;
- (void)moveSetFromIndex:(NSInteger)from toIndex:(NSInteger)to;
- (void)presentTileSheetForFileId:(long long)fileId;
- (void)clearRecentTapped;
- (void)clearRecent;
- (void)clearRecentReactionsTapped;
- (void)clearRecentReactions;
- (void)removeCurrentFavourite;
- (void)toggleEditing;
- (void)commitOrder;
- (void)searchTextChanged:(NSString *)text;
- (NSString *)trimmedQuery;
- (void)endSearch;
- (void)runSearch;
- (void)openPage:(TGStickersPage)page;
- (void)openOwnedSets;
- (void)openEmojiKeywords;
- (void)openSet:(TDStickerSetInfo *)set;
- (void)previewedSet:(TDStickerSetInfo *)set becameInstalled:(BOOL)installed;
@end
