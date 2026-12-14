#import "TGOwnedStickerSetsViewController.h"
#import "TGOwnedSetsListBridge.h"
#import "TGOwnedSetPageMerge.h"
#import "TGStickerCatalogService.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"
#import "TGAccountInfoService.h"
#import "TGStickerSetEditorViewController.h"
#import "TGStickerThumbnailCache.h"
#import "TGStringTruncation.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableStickerSetRowData.h"

static const CGFloat kCoverSide = 40.0f;
static const NSInteger kOwnedSetsPageSize = 100;

@interface TGOwnedStickerSetsViewController () <TGOwnedSetsListHandler>

@property (nonatomic, strong) TGOwnedSetsListBridge *list;
@property (nonatomic, strong) NSArray *sets;
@property (nonatomic, assign) BOOL setsLoaded;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, strong) NSMutableSet *thumbnailsRequested;
@property (nonatomic, assign) BOOL refreshPending;
@property (nonatomic, copy) void (^loadCompletion)(TGOwnedSetsModels *container, NSError *error);

@end

@implementation TGOwnedStickerSetsViewController

- (instancetype)init {
	TGOwnedSetsListBridge *list = [[TGOwnedSetsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	_thumbnailsRequested = [NSMutableSet set];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService currentUserWithCompletion:^(TDUser *user, TDError *error) {
		weakSelf.userId = user.identifier;
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (self.setsLoaded)
		[self reload];
}

- (void)reload {
	self.generation++;
	self.loadingMore = NO;
	self.exhausted = NO;
	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService
		ownedStickerSetsFromSetId:0
							limit:kOwnedSetsPageSize
					   completion:^(NSArray *sets, __unused NSInteger total, __unused TDError *error) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf || strongSelf.generation != generation)
							   return;
						   strongSelf.setsLoaded = YES;
						   strongSelf.sets = sets;
						   strongSelf.exhausted = (NSInteger)strongSelf.sets.count < kOwnedSetsPageSize;
						   [strongSelf refreshIfLoaded];
						   [strongSelf finishLoad];
					   }];
}

- (void)finishLoad {
	void (^completion)(TGOwnedSetsModels *, NSError *) = self.loadCompletion;
	if (!completion)
		return;
	self.loadCompletion = nil;
	TGOwnedSetsModels *container = [[TGOwnedSetsModels alloc] init];
	container.models = [self buildModels];
	completion(container, nil);
}

- (void)createTapped {
	TGStickerSetEditorViewController *editor = [[TGStickerSetEditorViewController alloc] init];
	editor.userId = self.userId;
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)openSet:(TDStickerSetInfo *)set {
	TGStickerSetEditorViewController *editor = [[TGStickerSetEditorViewController alloc] init];
	editor.userId = self.userId;
	editor.setInfo = set;
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)thumbnailArrived {
	if (self.refreshPending)
		return;
	self.refreshPending = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.refreshPending = NO;
		[strongSelf refreshIfLoaded];
	});
}

- (UIImage *)coverForSet:(TDStickerSetInfo *)set {
	NSString *title = set.title;
	NSString *initials = title.length ? [TGSafeFirstCharacter(title) uppercaseString] : @"?";
	UIImage *placeholder = [TGIcons avatarWithInitials:initials size:kCoverSide
											  colourId:set.identifier];
	TDSticker *cover = set.covers.firstObject;
	long long fileId = TGStickerPreviewFileId(cover);
	NSString *uniqueId = TGStickerPreviewUniqueId(cover);
	if (fileId <= 0 || !uniqueId.length)
		return placeholder;
	UIImage *cached = [TGStickerThumbnailCache cachedThumbnailForUniqueId:uniqueId side:kCoverSide];
	if (cached)
		return cached;
	if (![self.thumbnailsRequested containsObject:uniqueId]) {
		[self.thumbnailsRequested addObject:uniqueId];
		__weak typeof(self) weakSelf = self;
		[TGStickerThumbnailCache thumbnailForFileId:fileId
										   uniqueId:uniqueId
											   side:kCoverSide
										 completion:^(UIImage *image) {
											 __strong typeof(weakSelf) strongSelf = weakSelf;
											 if (!strongSelf)
												 return;
											 [strongSelf.thumbnailsRequested removeObject:uniqueId];
											 if (image)
												 [strongSelf thumbnailArrived];
										 }];
	}
	return placeholder;
}

- (TGTableStickerSetRowData *)rowDataForSet:(TDStickerSetInfo *)set {
	return [TGTableStickerSetRowData dataWithSetId:set.identifier
										   cover:[self coverForSet:set]
										   title:set.title
										   countText:TGStr_StickerPack_StickerCount(set.size)];
}

- (NSArray *)buildModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.sets.count];
	for (TDStickerSetInfo *set in self.sets)
		[models addObject:[self rowDataForSet:set]];
	return models;
}

- (void)refreshIfLoaded {
	if (!self.isViewLoaded)
		return;
	self.list.models = [self buildModels];
	[self refreshScreen];
}

- (NSString *)setsFooter {
	return self.sets.count ? TGStr_Stickers_OwnedSetsFooter() : TGStr_Stickers_NoOwnedSets();
}

- (BOOL)isLoading {
	return !self.setsLoaded;
}

- (BOOL)canLoadMore {
	return !self.loadingMore && !self.exhausted && self.sets.count != 0;
}

- (void)loadMoreSets {
	if (self.loadingMore || self.exhausted || !self.sets.count)
		return;
	TDStickerSetInfo *last = [self.sets lastObject];
	int64_t offsetSetId = last.identifier;
	if (!offsetSetId) {
		self.exhausted = YES;
		return;
	}
	self.loadingMore = YES;
	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService
		ownedStickerSetsFromSetId:offsetSetId
							limit:kOwnedSetsPageSize
					   completion:^(NSArray *sets, __unused NSInteger total, __unused TDError *error) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf || strongSelf.generation != generation)
							   return;
						   strongSelf.loadingMore = NO;
						   NSArray *merged = TGOwnedSetsWithPageAppended(strongSelf.sets, sets);
						   if (!merged || (NSInteger)sets.count < kOwnedSetsPageSize)
							   strongSelf.exhausted = YES;
						   if (!merged)
							   return;
						   strongSelf.sets = merged;
						   [strongSelf refreshIfLoaded];
					   }];
}

- (void)loadModelsWithCompletion:(void (^)(TGOwnedSetsModels *container, NSError *error))completion {
	self.loadCompletion = completion;
	[self reload];
}

- (void)selectModel:(TGTableStickerSetRowData *)model {
	for (TDStickerSetInfo *set in self.sets) {
		if (set.identifier == model.setId) {
			[self openSet:set];
			return;
		}
	}
}

@end
