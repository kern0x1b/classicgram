#import "TGStickersViewController.h"
#import "TGStickersViewControllerInternal.h"
#import "TGStickersDataSource.h"
#import "TGStickersScreen.h"
#import "TGClient+Stickers.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"

const CGFloat kStickersSearchBarHeight = 44.0f;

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

const NSInteger kStickersPageMasks = 5;
const NSInteger kStickersPageEmoji = 6;
const NSInteger kStickersPageEmojiTrending = 7;
const NSInteger kStickersPageEmojiArchived = 8;
const NSInteger kStickersPageMasksArchived = 9;
const NSInteger kStickersPageRecent = 10;
const NSInteger kStickersPagePremium = 11;
const NSInteger kStickersPageGreeting = 12;

const NSInteger kSearchLimit = 40;
const NSInteger kPremiumLimit = 40;

NSString *const TGStickerLoopAnimatedKey = @"TGStickerLoopAnimated";
NSString *const TGStickerLargeEmojiKey = @"TGStickerLargeEmoji";

NSString *TGStickersSuggestModeName(TGStickerSuggestMode mode) {
	switch (mode) {
		case TGStickerSuggestModeInstalled:
			return TGStr_Stickers_SuggestAdded();
		case TGStickerSuggestModeNone:
			return TGStr_Stickers_SuggestNone();
		default:
			return TGStr_Stickers_SuggestAll();
	}
}

BOOL TGStickersPageIsGrid(NSInteger page) {
	return page == TGStickersPageFavourites || page == TGStickersPageSet ||
		page == kStickersPageRecent || page == kStickersPagePremium || page == kStickersPageGreeting;
}

NSString *TGStickersCacheKey(long long fileId, CGFloat side) {
	return [NSString stringWithFormat:@"%lld-%d", fileId, (int)side];
}

static UIImageView *TGStickersDisclosureView(void) {
	UIImage *arrow = TGLocalizedDirectionalImage([UIImage imageNamed:@"MenuDisclosureIndicator.png"]);
	if (!arrow)
		return nil;
	UIImage *highlightedArrow = [UIImage imageNamed:@"MenuDisclosureIndicator_Highlighted.png"];
	return [[UIImageView alloc] initWithImage:arrow highlightedImage:highlightedArrow];
}

void TGStickersApplyDisclosure(UITableViewCell *cell) {
	UIImageView *arrow = TGStickersDisclosureView();
	if (!arrow) {
		cell.accessoryView = nil;
		cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
		return;
	}
	cell.accessoryType = UITableViewCellAccessoryNone;
	cell.accessoryView = arrow;
}

@implementation TGStickersViewController

- (instancetype)initWithPage:(TGStickersPage)page {
	TGStickersDataSource *source = [[TGStickersDataSource alloc] initWithPage:page];
	self = [super initWithBuilder:^{ return TGStickersScreenBuild(source); } style:TGStickersScreenStyle(source)];
	if (self) {
		_page = page;
		_source = source;
		source.controller = self;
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
		case TGStickersPageSet: {
			NSString *title = [self currentSetTitle];
			return title.length ? title : TGStr_EmojiInput_TabStickers();
		}
		default:
			return TGStr_EmojiInput_TabStickers();
	}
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

- (NSString *)archiveCheckStickerType {
	if (self.page == TGStickersPageSet) {
		if ([self currentSetKind] == TDStickerTypeKindStickerTypeMask)
			return @"stickerTypeMask";
		if ([self currentSetKind] == TDStickerTypeKindStickerTypeCustomEmoji)
			return @"stickerTypeCustomEmoji";
		return @"stickerTypeRegular";
	}
	if ([self isMaskPage])
		return @"stickerTypeMask";
	if ([self isEmojiListPage])
		return @"stickerTypeCustomEmoji";
	return @"stickerTypeRegular";
}

- (TGStickersPage)archivedPageForStickerType:(NSString *)stickerType {
	if ([stickerType isEqualToString:@"stickerTypeMask"])
		return (TGStickersPage)kStickersPageMasksArchived;
	if ([stickerType isEqualToString:@"stickerTypeCustomEmoji"])
		return (TGStickersPage)kStickersPageEmojiArchived;
	return TGStickersPageArchived;
}

- (void)fetchArchivedSnapshotOfType:(NSString *)stickerType
						  completion:(void (^)(NSArray *, NSInteger, TDError *))completion {
	TGClient *client = [TGClient shared];
	if ([stickerType isEqualToString:@"stickerTypeMask"]) {
		[client archivedMaskStickerSetsFromSetId:0 limit:kArchivedPageSize completion:completion];
		return;
	}
	if ([stickerType isEqualToString:@"stickerTypeCustomEmoji"]) {
		[client archivedEmojiStickerSetsFromSetId:0 limit:kArchivedPageSize completion:completion];
		return;
	}
	[client archivedStickerSetsFromSetId:0 limit:kArchivedPageSize completion:completion];
}

- (void)captureArchivedSnapshot {
	NSString *stickerType = [self archiveCheckStickerType];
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

- (void)checkAutoArchivedSets {
	NSSet *before = self.archivedIdsBeforeInstall;
	if (!before)
		return;

	NSString *stickerType = [self archiveCheckStickerType];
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
		[strongSelf presentSheetWithTitle:title actions:actions];
	};
	[self fetchArchivedSnapshotOfType:stickerType completion:completion];
}

- (BOOL)stickerTypeMatchesTrendingDisplay:(NSString *)stickerType {
	if ((NSInteger)self.page == kStickersPageEmojiTrending)
		return [stickerType isEqualToString:@"stickerTypeCustomEmoji"];
	return [stickerType isEqualToString:@"stickerTypeRegular"];
}

- (BOOL)installedStickerSetsChangeAffectsThisPage:(NSString *)stickerType {
	if ([self isMaskPage])
		return [stickerType isEqualToString:@"stickerTypeMask"];
	if ([self isEmojiListPage])
		return [stickerType isEqualToString:@"stickerTypeCustomEmoji"];
	if (self.page == TGStickersPageRoot)
		return [stickerType isEqualToString:@"stickerTypeRegular"];
	if ([self isTrendingPage])
		return [self stickerTypeMatchesTrendingDisplay:stickerType];
	return NO;
}

- (void)installedStickerSetsChanged:(NSNotification *)note {
	if (![self installedStickerSetsChangeAffectsThisPage:note.userInfo[TGInstalledStickerSetsTypeKey]])
		return;
	if (self.loaded && !self.editing && !self.searching)
		[self reload];
}

- (BOOL)trendingStickerSetsChangeAffectsThisPage:(NSString *)stickerType {
	if (![self isTrendingPage])
		return NO;
	return [self stickerTypeMatchesTrendingDisplay:stickerType];
}

- (void)trendingStickerSetsChanged:(NSNotification *)note {
	if (![self trendingStickerSetsChangeAffectsThisPage:note.userInfo[TGTrendingStickerSetsTypeKey]])
		return;
	if (self.loaded && !self.editing && !self.searching)
		[self reloadTrending];
}

- (void)favoriteStickersChanged:(__unused NSNotification *)note {
	if (self.page != TGStickersPageFavourites)
		return;
	if (self.loaded && !self.editing && !self.searching)
		[self reload];
}

- (void)recentStickersChanged:(__unused NSNotification *)note {
	if ((NSInteger)self.page != kStickersPageRecent)
		return;
	if (self.loaded && !self.editing && !self.searching)
		[self reload];
}

- (void)dealloc {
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
	self.stickerSetsObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGInstalledStickerSetsDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf installedStickerSetsChanged:note];
				}];

	self.trendingStickerSetsObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGTrendingStickerSetsDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf trendingStickerSetsChanged:note];
				}];

	self.favoriteStickersObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGFavoriteStickersDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf favoriteStickersChanged:note];
				}];

	self.recentStickersObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGRecentStickersDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf recentStickersChanged:note];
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
	if (!TGStickersPageIsGrid(self.page))
		return;
	NSInteger columns = [self gridColumns];
	if (columns != self.gridColumnCount) {
		self.gridColumnCount = columns;
		[self refreshScreen];
	}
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
