#import "TGOwnedStickerSetsViewController.h"
#import "TGOwnedSetsScreen.h"
#import "TGOwnedSetPageMerge.h"
#import "TGStickerCatalogService.h"
#import "TGAccountInfoService.h"
#import "TGStickerSetEditorViewController.h"
#import "TGStickerThumbnailCache.h"
#import "TGStringTruncation.h"
#import "TGTableRow.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static const CGFloat kCoverSide = 40.0f;
static const NSInteger kOwnedSetsPageSize = 100;

@interface TGOwnedStickerSetsViewController () <TGOwnedSetsScreenSource>

@property (nonatomic, strong) NSArray *sets;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, strong) NSMutableSet *thumbnailsRequested;
@property (nonatomic, assign) BOOL refreshPending;

@end

@implementation TGOwnedStickerSetsViewController

- (instancetype)init {
	__block __weak TGOwnedStickerSetsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGOwnedSetsScreenBuild(source); } style:TGOwnedSetsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_thumbnailsRequested = [NSMutableSet set];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService accountInfoWithCompletion:^(NSDictionary *account, TDError *error) {
		weakSelf.userId = [account[@"id"] longLongValue];
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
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
						   strongSelf.loaded = YES;
						   strongSelf.sets = sets ?: @[];
						   strongSelf.exhausted = (NSInteger)strongSelf.sets.count < kOwnedSetsPageSize;
						   [strongSelf refreshScreen];
					   }];
}

- (void)createTapped {
	TGStickerSetEditorViewController *editor = [[TGStickerSetEditorViewController alloc] init];
	editor.userId = self.userId;
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)openSet:(NSDictionary *)set {
	TGStickerSetEditorViewController *editor = [[TGStickerSetEditorViewController alloc] init];
	editor.userId = self.userId;
	editor.set = set;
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
		[strongSelf refreshScreen];
	});
}

- (UIImage *)coverForSet:(NSDictionary *)set {
	NSString *title = set[@"title"];
	NSString *initials = title.length ? [TGSafeFirstCharacter(title) uppercaseString] : @"?";
	UIImage *placeholder = [TGIcons avatarWithInitials:initials size:kCoverSide
											  colourId:[set[@"id"] longLongValue]];
	NSArray *covers = set[@"covers"];
	NSDictionary *cover = covers.count ? covers[0] : nil;
	long long thumbId = [cover[@"thumbId"] longLongValue];
	NSString *uniqueId = thumbId ? cover[@"thumbUniqueId"] : cover[@"uniqueId"];
	if (!uniqueId.length)
		return placeholder;
	UIImage *cached = [TGStickerThumbnailCache cachedThumbnailForUniqueId:uniqueId side:kCoverSide];
	if (cached)
		return cached;
	if (![self.thumbnailsRequested containsObject:uniqueId]) {
		[self.thumbnailsRequested addObject:uniqueId];
		long long fileId = thumbId ?: [cover[@"fileId"] longLongValue];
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

- (TGTableRow *)rowForSet:(NSDictionary *)set {
	__weak typeof(self) weakSelf = self;
	NSString *identifier = [NSString stringWithFormat:@"set.%lld", [set[@"id"] longLongValue]];
	NSString *subtitle = TGStr_StickerPack_StickerCount([set[@"count"] integerValue]);
	return [TGTableRow imageRowWithIdentifier:identifier
										title:set[@"title"] ?: @""
									 subtitle:subtitle
										image:[self coverForSet:set]
									   action:^{ [weakSelf openSet:set]; }];
}

- (NSArray *)createRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow actionRowWithIdentifier:@"create"
											title:TGStr_ImportStickerPack_CreateNewStickerSet()
										  enabled:YES
										   action:^{ [weakSelf createTapped]; }] ];
}

- (NSArray *)setRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *set in self.sets)
		[rows addObject:[self rowForSet:set]];
	return rows;
}

- (NSString *)setsFooter {
	return self.sets.count ? TGStr_Stickers_OwnedSetsFooter() : TGStr_Stickers_NoOwnedSets();
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (BOOL)canLoadMore {
	return !self.loadingMore && !self.exhausted && self.sets.count != 0;
}

- (void)loadMoreSets {
	if (self.loadingMore || self.exhausted || !self.sets.count)
		return;
	NSDictionary *last = [self.sets lastObject];
	int64_t offsetSetId = [last[@"id"] longLongValue];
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
						   [strongSelf refreshScreen];
					   }];
}

@end
