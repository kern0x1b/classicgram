#import "TGStarsListController.h"
#import "TGStarsListContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableBadgeRowData.h"

@interface TGStarsListController ()

@property (nonatomic, strong) id<TGStarsListBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStarsListController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStarsListBridge>)bridge {
	__block __weak TGStarsListController *controller = nil;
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
	__weak TGStarsListController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStarsListController *strongSelf = weakSelf;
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
	TGStarsListContent *content = [self.bridge content];
	__weak TGStarsListController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:content.screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.segmentedTitles = content.tabTitles;
	screen.segmentedSelected = content.selectedTab;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectTab:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundList;
	screen.segmentedBarInset = 6;
	screen.segmentedStyle = TGSegmentedStylePillTabs;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:content.commentText];
	section1.loading = content.isLoading;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.emptyFooter = content.emptyText;
	section1.hasMore = content.hasMoreRows;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreRows]; };
	for (id<TGStarsListItem> item in content.rows) {
	    if (item.isBadge) [section1 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] height:51 data:[TGTableBadgeRowData dataWithTitle:item.title badge:item.badge detail:item.subtitle destructive:item.destructive]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isSubtitle) [section1 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isValueAction) [section1 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title detail:item.value copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isDisclosure) [section1 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title detail:nil action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isValuePlain) [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title detail:item.value copyable:NO]];
	}
	[screen addSection:section1];
	return screen;
}

@end
