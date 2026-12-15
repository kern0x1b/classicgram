#import "TGStickersViewController.h"
#import "TGStickersViewControllerInternal.h"
#import "TGStickersListBridge.h"
#import "TGStickerCatalogService.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationCatalog.h"
#import "TGWebPCoverLoader.h"
#import "TGPerfSlow.h"
#import "TGDeferredRefresh.h"

const CGFloat kSetRowHeight = 51.0f;
const CGFloat kCoverSide = 40.0f;

const CGFloat kTileSide = 72.0f;
const CGFloat kTileGap = 4.0f;
const CGFloat kTileInset = 2.0f;
const CGFloat kGridRowHeight = 78.0f;

const CGFloat kTrendRowHeight = 78.0f;
const CGFloat kTrendCoverSide = 34.0f;

const NSInteger kArchivedPageSize = 20;
const NSInteger kTrendingPageSize = 20;

const NSUInteger kCoverCacheLimit = 220;
const NSUInteger kCoverCacheByteLimit = 8 * 1024 * 1024;

const NSInteger kSearchLimit = 40;
const NSInteger kPremiumLimit = 40;

static const int64_t kDeferredRefreshDelayNanoseconds = 100 * NSEC_PER_MSEC;

NSString *TGStickersSuggestModeName(TGStickerSuggestMode mode) {
	switch (mode) {
		case TGStickerSuggestModeAll:
			return TGStr_Stickers_SuggestAll();
		case TGStickerSuggestModeInstalled:
			return TGStr_Stickers_SuggestAdded();
		case TGStickerSuggestModeNone:
			return TGStr_Stickers_SuggestNone();
	}
	return TGStr_Stickers_SuggestAll();
}

NSString *TGStickersCacheKey(long long fileId, CGFloat side) {
	return [NSString stringWithFormat:@"%lld-%d", fileId, (int)side];
}

@implementation TGStickersViewController

- (instancetype)initWithPage:(TGStickersPage)page {
	_page = page;
	TGStickersListBridge *list = [[TGStickersListBridge alloc] init];
	list.handler = (id)self;
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_sets = [NSMutableArray array];
		_covers = [NSMutableDictionary dictionary];
		_coverOrder = [NSMutableArray array];
		_coversInFlight = [NSMutableSet set];
		_pendingInstallIds = [NSMutableSet set];
		_searchText = @"";
	}
	return self;
}

- (BOOL)isMaskPage {
	return (NSInteger)self.page == kStickersPageMasks;
}

- (BOOL)isEmojiListPage {
	return (NSInteger)self.page == kStickersPageEmoji;
}

- (BOOL)isTwoSectionListPage {
	return [self isMaskPage] || [self isEmojiListPage];
}

- (BOOL)isTrendingPage {
	return self.page == TGStickersPageTrending ||
		(NSInteger)self.page == kStickersPageEmojiTrending;
}

- (BOOL)isArchivePage {
	return self.page == TGStickersPageArchived ||
		(NSInteger)self.page == kStickersPageEmojiArchived ||
		(NSInteger)self.page == kStickersPageMasksArchived;
}

- (BOOL)isReorderPage {
	return self.page == TGStickersPageRoot || [self isTwoSectionListPage];
}

- (BOOL)isFavouritesOrRecentPage {
	return self.page == TGStickersPageFavourites || (NSInteger)self.page == kStickersPageRecent;
}

- (BOOL)showsSearchBar {
	return [self isMaskPage] || self.page == TGStickersPageRoot || [self isTrendingPage];
}

- (NSString *)pageTitle {
	if ([self isMaskPage])
		return TGStr_Paint_Masks();
	if ([self isEmojiListPage])
		return TGStr_StickersList_EmojiItem();
	if ((NSInteger)self.page == kStickersPageEmojiTrending)
		return TGStr_EmojiInput_TrendingEmoji();
	if ((NSInteger)self.page == kStickersPageEmojiArchived)
		return TGStr_StickersList_ArchivedEmojiItem();
	if ((NSInteger)self.page == kStickersPageMasksArchived)
		return TGStr_StickerPacksSettings_ArchivedMasks();
	if ((NSInteger)self.page == kStickersPageRecent)
		return TGStr_Stickers_FrequentlyUsed();
	if ((NSInteger)self.page == kStickersPagePremium)
		return TGStr_Stickers_PremiumStickers();
	if ((NSInteger)self.page == kStickersPageGreeting)
		return TGStr_Stickers_GreetingStickersTitle();
	switch (self.page) {
		case TGStickersPageTrending:
			return TGStr_StickerPacksSettings_TrendingStickers();
		case TGStickersPageArchived:
			return TGStr_StickerPacksSettings_ArchivedPacks();
		case TGStickersPageFavourites:
			return TGStr_Stickers_FavoriteStickers();
		case TGStickersPageRoot:
			return TGStr_EmojiInput_TabStickers();
		case TGStickersPageSet: {
			NSString *title = [self currentSetTitle];
			return title.length ? title : TGStr_EmojiInput_TabStickers();
		}
	}
	return TGStr_EmojiInput_TabStickers();
}

- (NSString *)currentSetTitle {
	return self.set ? self.set.title : self.setInfo.title;
}

- (BOOL)currentSetInstalled {
	if (self.installedOverride)
		return self.installedOverride.boolValue;
	return self.set ? self.set.isInstalled : self.setInfo.isInstalled;
}

- (TDStickerTypeKind)currentSetKind {
	TDStickerType *type = self.set ? self.set.stickerType : self.setInfo.stickerType;
	return type.kind;
}

- (BOOL)currentSetIsEditable {
	return self.page == TGStickersPageSet &&
		[self currentSetInstalled] &&
		(self.set ? self.set.isOwned : self.setInfo.isOwned) &&
		[self currentSetKind] != TDStickerTypeKindStickerTypeCustomEmoji;
}

- (NSInteger)setStickerCount {
	NSInteger count = (NSInteger)self.stickers.count;
	if (count == 0)
		count = self.set ? (NSInteger)self.set.stickers.count : self.setInfo.size;
	return count;
}

- (TDStickerTypeKind)archiveCheckStickerType {
	if (self.page == TGStickersPageSet)
		return [self currentSetKind];
	if ([self isMaskPage])
		return TDStickerTypeKindStickerTypeMask;
	if ([self isEmojiListPage])
		return TDStickerTypeKindStickerTypeCustomEmoji;
	return TDStickerTypeKindStickerTypeRegular;
}

- (TGStickersPage)archivedPageForStickerType:(TDStickerTypeKind)stickerType {
	switch (stickerType) {
		case TDStickerTypeKindStickerTypeMask:
			return (TGStickersPage)kStickersPageMasksArchived;
		case TDStickerTypeKindStickerTypeCustomEmoji:
			return (TGStickersPage)kStickersPageEmojiArchived;
		case TDStickerTypeKindStickerTypeRegular:
		case TDStickerTypeKindUnknown:
			return TGStickersPageArchived;
	}
}

- (void)fetchArchivedSnapshotOfType:(TDStickerTypeKind)stickerType
						  completion:(void (^)(NSArray *, NSInteger, TDError *))completion {
	switch (stickerType) {
		case TDStickerTypeKindStickerTypeMask:
			[TGStickerCatalogService archivedMaskStickerSetsFromSetId:0 limit:kArchivedPageSize completion:completion];
			break;
		case TDStickerTypeKindStickerTypeCustomEmoji:
			[TGStickerCatalogService archivedEmojiStickerSetsFromSetId:0 limit:kArchivedPageSize completion:completion];
			break;
		case TDStickerTypeKindStickerTypeRegular:
		case TDStickerTypeKindUnknown:
			[TGStickerCatalogService archivedStickerSetsFromSetId:0 limit:kArchivedPageSize completion:completion];
			break;
	}
}

- (void)captureArchivedSnapshot {
	TDStickerTypeKind stickerType = [self archiveCheckStickerType];
	__weak typeof(self) weakSelf = self;
	void (^completion)(NSArray *, NSInteger, TDError *) = ^(NSArray *sets, __unused NSInteger total, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;
		NSMutableSet *ids = [NSMutableSet set];
		for (TDStickerSetInfo *set in sets)
			[ids addObject:@(set.identifier)];
		strongSelf.archivedIdsBeforeInstall = ids;
	};
	[self fetchArchivedSnapshotOfType:stickerType completion:completion];
}

- (void)checkAutoArchivedSetsWithAnchor:(CGRect)anchor {
	NSSet *before = self.archivedIdsBeforeInstall;
	if (!before)
		return;

	TDStickerTypeKind stickerType = [self archiveCheckStickerType];
	__weak typeof(self) weakSelf = self;
	void (^completion)(NSArray *, NSInteger, TDError *) = ^(NSArray *sets, __unused NSInteger total, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;

		NSMutableSet *ids = [NSMutableSet set];
		BOOL foundNewlyArchived = NO;
		for (TDStickerSetInfo *set in sets) {
			[ids addObject:@(set.identifier)];
			if (![before containsObject:@(set.identifier)])
				foundNewlyArchived = YES;
		}
		strongSelf.archivedIdsBeforeInstall = ids;
		if (!foundNewlyArchived)
			return;

		NSString *title = TGStr_ArchivedPacksAlert_Title();
		TGActionSheetAction *showArchiveAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_StoryList_ContextShowArchive() action:@"openArchive"];
		TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_OK() action:@"cancel" type:TGActionSheetActionTypeCancel];
		NSArray *actions = @[ showArchiveAction, cancelAction ];
		[strongSelf presentSheetWithTitle:title actions:actions anchor:anchor];
	};
	[self fetchArchivedSnapshotOfType:stickerType completion:completion];
}

- (BOOL)stickerTypeMatchesTrendingDisplay:(TDStickerType *)stickerType {
	if ((NSInteger)self.page == kStickersPageEmojiTrending)
		return stickerType.kind == TDStickerTypeKindStickerTypeCustomEmoji;
	return stickerType.kind == TDStickerTypeKindStickerTypeRegular;
}

- (BOOL)installedStickerSetsChangeAffectsThisPage:(TDStickerType *)stickerType {
	if ([self isMaskPage])
		return stickerType.kind == TDStickerTypeKindStickerTypeMask;
	if ([self isEmojiListPage])
		return stickerType.kind == TDStickerTypeKindStickerTypeCustomEmoji;
	if (self.page == TGStickersPageRoot)
		return stickerType.kind == TDStickerTypeKindStickerTypeRegular;
	if ([self isTrendingPage])
		return [self stickerTypeMatchesTrendingDisplay:stickerType];
	return NO;
}

- (void)installedStickerSetsChanged:(TGInstalledStickerSetsDidChangePayload *)payload {
	if (!payload.stickerType || ![self installedStickerSetsChangeAffectsThisPage:payload.stickerType])
		return;
	if (self.loaded && !self.editing && !self.searching) {
		NSTimeInterval slowStart = TGPerfSlowBegin();
		[self reload];
		TGPerfSlowFinish(@"stickers installed sets change", slowStart);
	}
}

- (BOOL)trendingStickerSetsChangeAffectsThisPage:(TDStickerType *)stickerType {
	if (![self isTrendingPage])
		return NO;
	return [self stickerTypeMatchesTrendingDisplay:stickerType];
}

- (void)trendingStickerSetsChanged:(TGTrendingStickerSetsDidChangePayload *)payload {
	if (!payload.stickerType || ![self trendingStickerSetsChangeAffectsThisPage:payload.stickerType])
		return;
	if (self.loaded && !self.editing && !self.searching) {
		NSTimeInterval slowStart = TGPerfSlowBegin();
		[self reloadTrending];
		TGPerfSlowFinish(@"stickers trending sets change", slowStart);
	}
}

- (void)favoriteStickersChanged {
	if (self.page != TGStickersPageFavourites)
		return;
	if (self.loaded && !self.editing && !self.searching) {
		NSTimeInterval slowStart = TGPerfSlowBegin();
		[self reload];
		TGPerfSlowFinish(@"stickers favourite change", slowStart);
	}
}

- (void)recentStickersChanged {
	if ((NSInteger)self.page != kStickersPageRecent)
		return;
	if (self.loaded && !self.editing && !self.searching) {
		NSTimeInterval slowStart = TGPerfSlowBegin();
		[self reload];
		TGPerfSlowFinish(@"stickers recent change", slowStart);
	}
}

- (void)dealloc {
	[self.coverLoader invalidate];
	if (self.stickerSetsObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.stickerSetsObserverToken];
	if (self.trendingStickerSetsObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.trendingStickerSetsObserverToken];
	if (self.favoriteStickersObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.favoriteStickersObserverToken];
	if (self.recentStickersObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.recentStickersObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	self.stickerSetsObserverToken = [TGInstalledStickerSetsDidChange
		observeObject:nil
				queue:[NSOperationQueue mainQueue]
				block:^(TGInstalledStickerSetsDidChangePayload *payload) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf installedStickerSetsChanged:payload];
				}];

	self.trendingStickerSetsObserverToken = [TGTrendingStickerSetsDidChange
		observeObject:nil
				queue:[NSOperationQueue mainQueue]
				block:^(TGTrendingStickerSetsDidChangePayload *payload) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf trendingStickerSetsChanged:payload];
				}];

	self.favoriteStickersObserverToken = [TGFavoriteStickersDidChange observeOnMainQueue:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf favoriteStickersChanged];
	}];

	self.recentStickersObserverToken = [TGRecentStickersDidChange observeOnMainQueue:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf recentStickersChanged];
	}];

	[self reload];

	if (self.page == TGStickersPageTrending || self.page == TGStickersPageSet)
		[self captureArchivedSnapshot];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (([self isReorderPage] || [self isFavouritesOrRecentPage]) &&
		self.loaded && !self.editing && !self.searching)
		[self reload];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	if (self.isMovingFromParentViewController || self.isBeingDismissed)
		[self.coverLoader invalidate];
	TGActionSheet *sheet = self.currentActionSheet;
	if (sheet) {
		[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
		self.currentActionSheet = nil;
	}
	if (self.editing)
		[self setEditing:NO animated:NO];
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runSearch)
											   object:nil];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	NSInteger columns = [self gridColumns];
	if (columns == self.gridColumnCount)
		return;
	self.gridColumnCount = columns;
	if (TGStickersPageIsGrid(self.page))
		[self refreshScreen];
}

- (TGDeferredRefresh *)deferredRefresh {
	if (!_deferredRefresh) {
		__weak typeof(self) weakSelf = self;
		_deferredRefresh = [[TGDeferredRefresh alloc] initWithSchedule:^(dispatch_block_t work) {
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, kDeferredRefreshDelayNanoseconds), dispatch_get_main_queue(), work);
		} action:^{
			NSTimeInterval slowStart = TGPerfSlowBegin();
			[weakSelf refreshScreen];
			TGPerfSlowFinish(@"stickers deferred refresh", slowStart);
		}];
	}
	return _deferredRefresh;
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	[self flushCovers];
	[self refreshScreen];
}

- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
	if (editing == self.editing) {
		[super setEditing:editing animated:animated];
		return;
	}
	if (editing) {
		self.orderBeforeEdit = [NSArray arrayWithArray:self.sets];
	} else {
		[self commitOrder];
	}
	[super setEditing:editing animated:animated];
	[self refreshScreen];
}

@end
