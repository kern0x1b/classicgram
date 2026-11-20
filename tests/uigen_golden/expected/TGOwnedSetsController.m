#import "TGOwnedSetsController.h"
#import "TGOwnedSetsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableStickerSetRowData.h"

@interface TGOwnedSetsController ()

@property (nonatomic, strong) id<TGOwnedSetsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGOwnedSetsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGOwnedSetsBridge>)bridge {
	__block __weak TGOwnedSetsController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	self.ownedBridge = bridge;
	self.bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.bridge == nil)
		[NSException raise:NSInternalInconsistencyException format:@"%@ has no bridge: pass one to initWithBridge:, or set bridge in init", NSStringFromClass([self class])];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGOwnedSetsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGOwnedSetsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TGTableScreen *)buildScreen {
	TGOwnedSetsContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	BOOL isLoading = [self.bridge isLoading];
	NSString *setsFooter = [self.bridge setsFooter];
	__weak TGOwnedSetsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Stickers_MyStickerSets() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[TGTableRow actionRowWithIdentifier:@"section1_row1" title:TGStr_ImportStickerPack_CreateNewStickerSet() enabled:YES action:^{ [weakSelf.bridge createTapped]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:setsFooter];
	section2.loading = isLoading;
	section2.loadFailed = self.loadFailed;
	section2.loadingFooter = TGStr_Channel_NotificationLoading();
	section2.hasMore = canLoadMore;
	section2.loadMoreAction = ^{ [weakSelf.bridge loadMoreSets]; };
	for (id<TGOwnedSetsItem> item in content.sets) {
	    [section2 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.setId] height:44 data:[TGTableStickerSetRowData dataWithSetId:item.setId cover:item.cover title:item.title countText:item.countText]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section2];
	return screen;
}

@end
