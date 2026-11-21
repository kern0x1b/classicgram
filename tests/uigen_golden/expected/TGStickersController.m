#import "TGStickersController.h"
#import "TGStickersContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableStickerSetRowData.h"
#import "TGTableStickerTilesRowData.h"
#import "TGTableStickerTrendRowData.h"

@interface TGStickersController ()

@property (nonatomic, strong) id<TGStickersBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStickersController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStickersBridge>)bridge {
	__block __weak TGStickersController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:(bridge != nil && [bridge isGridPage]) ? TGTableStylePlain : TGTableStyleGrouped];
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
	__weak TGStickersController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStickersController *strongSelf = weakSelf;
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
	TGStickersContent *content = [self.bridge content];
	NSString *addTitle = [self.bridge addTitle];
	BOOL addVisible = [self.bridge addVisible];
	NSString *archiveFooter = [self.bridge archiveFooter];
	BOOL archiveHasMore = [self.bridge archiveHasMore];
	BOOL archiveLoading = [self.bridge archiveLoading];
	BOOL bottomDestructive = [self.bridge bottomDestructive];
	BOOL bottomEnabled = [self.bridge bottomEnabled];
	BOOL bottomPositive = [self.bridge bottomPositive];
	NSString *bottomTitle = [self.bridge bottomTitle];
	BOOL bottomVisible = [self.bridge bottomVisible];
	BOOL editBold = [self.bridge editBold];
	NSString *editStickersTitle = [self.bridge editStickersTitle];
	BOOL editStickersVisible = [self.bridge editStickersVisible];
	NSString *editTitle = [self.bridge editTitle];
	BOOL editVisible = [self.bridge editVisible];
	BOOL gridLoading = [self.bridge gridLoading];
	NSString *pageTitle = [self.bridge pageTitle];
	NSString *removeTitle = [self.bridge removeTitle];
	BOOL removeVisible = [self.bridge removeVisible];
	BOOL searchVisible = [self.bridge searchVisible];
	NSString *setsFooter = [self.bridge setsFooter];
	NSString *setsHeader = [self.bridge setsHeader];
	NSString *setsSearchFooter = [self.bridge setsSearchFooter];
	NSString *shareTitle = [self.bridge shareTitle];
	BOOL shareVisible = [self.bridge shareVisible];
	BOOL showsArchive = [self.bridge showsArchive];
	BOOL showsGrid = [self.bridge showsGrid];
	BOOL showsPages = [self.bridge showsPages];
	BOOL showsRecent = [self.bridge showsRecent];
	BOOL showsSearchSets = [self.bridge showsSearchSets];
	BOOL showsSets = [self.bridge showsSets];
	BOOL showsSettings = [self.bridge showsSettings];
	BOOL showsSubpages = [self.bridge showsSubpages];
	BOOL showsTrending = [self.bridge showsTrending];
	BOOL showsTwoSectionSets = [self.bridge showsTwoSectionSets];
	BOOL toggleEnabled = [self.bridge toggleEnabled];
	NSString *trendFooter = [self.bridge trendFooter];
	BOOL trendHasMore = [self.bridge trendHasMore];
	BOOL trendLoading = [self.bridge trendLoading];
	NSString *twoSectionFooter = [self.bridge twoSectionFooter];
	__weak TGStickersController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:pageTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem1 = [TGTableBarItem barItem];
	rightBarItem1.title = shareTitle;
	rightBarItem1.action = ^{ [weakSelf.bridge sharePressed]; [weakSelf refreshScreen]; };
	rightBarItem1.bold = NO;
	rightBarItem1.hidden = !(shareVisible);
	TGTableBarItem *rightBarItem2 = [TGTableBarItem barItem];
	rightBarItem2.title = addTitle;
	rightBarItem2.action = ^{ [weakSelf.bridge togglePressed]; [weakSelf refreshScreen]; };
	rightBarItem2.enabled = toggleEnabled;
	rightBarItem2.bold = YES;
	rightBarItem2.hidden = !(addVisible);
	TGTableBarItem *rightBarItem3 = [TGTableBarItem barItem];
	rightBarItem3.title = removeTitle;
	rightBarItem3.action = ^{ [weakSelf.bridge togglePressed]; [weakSelf refreshScreen]; };
	rightBarItem3.enabled = toggleEnabled;
	rightBarItem3.bold = NO;
	rightBarItem3.hidden = !(removeVisible);
	TGTableBarItem *rightBarItem4 = [TGTableBarItem barItem];
	rightBarItem4.title = editStickersTitle;
	rightBarItem4.action = ^{ [weakSelf.bridge editStickersPressed]; [weakSelf refreshScreen]; };
	rightBarItem4.bold = YES;
	rightBarItem4.hidden = !(editStickersVisible);
	TGTableBarItem *rightBarItem5 = [TGTableBarItem barItem];
	rightBarItem5.title = editTitle;
	rightBarItem5.action = ^{ [weakSelf.bridge editPressed]; [weakSelf refreshScreen]; };
	rightBarItem5.bold = editBold;
	rightBarItem5.hidden = !(editVisible);
	screen.rightBarItems = @[ rightBarItem1, rightBarItem2, rightBarItem3, rightBarItem4, rightBarItem5 ];
	screen.bottomButtonTitle = bottomTitle;
	screen.bottomButtonAction = ^{ [weakSelf.bridge bottomPressed]; [weakSelf refreshScreen]; };
	screen.bottomButtonEnabled = bottomEnabled;
	screen.bottomButtonHidden = !bottomVisible;
	screen.bottomButtonDestructive = bottomDestructive;
	screen.bottomButtonPositive = bottomPositive;
	screen.searchPlaceholder = TGStr_Stickers_Search();
	screen.searchHidden = !(searchVisible);
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"settings" header:nil footer:nil];
	for (id<TGStickersItem> item in content.settingsRows) {
	    if (item.isSwitch) [section1 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"settings_%@", item.identifier] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	    if (item.isDisclosure) [section1 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"settings_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsSettings) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"pages" header:nil footer:nil];
	for (id<TGStickersItem> item in content.pageRows) {
	    [section2 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"pages_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsPages) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"searchSets" header:setsHeader footer:setsSearchFooter];
	for (id<TGStickersItem> item in content.searchSetRows) {
	    [section3 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"searchSets_%@", item.identifier] height:51 data:[TGTableStickerSetRowData dataWithSlot:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsSearchSets) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"sets" header:setsHeader footer:setsFooter];
	section4.removeAction = ^(NSInteger value) { [weakSelf.bridge removeSet:value]; };
	section4.removeTitle = TGStr_Appearance_RemoveTheme();
	section4.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveSet:from to:to]; };
	for (id<TGStickersItem> item in content.setRows) {
	    [section4 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"sets_%@", item.identifier] height:51 data:[TGTableStickerSetRowData dataWithSlot:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsSets) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"recent" header:nil footer:nil];
	[section5 addRow:[TGTableRow destructiveRowWithIdentifier:@"recent_row1" title:TGStr_Stickers_ClearRecent() enabled:YES action:^{ [weakSelf.bridge clearRecentRows]; [weakSelf refreshScreen]; }]];
	[section5 addRow:[TGTableRow destructiveRowWithIdentifier:@"recent_row2" title:TGStr_Stickers_ClearRecentReactions() enabled:YES action:^{ [weakSelf.bridge clearRecentReactionsRows]; [weakSelf refreshScreen]; }]];
	if (showsRecent) [screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"subpages" header:nil footer:nil];
	for (id<TGStickersItem> item in content.subpageRows) {
	    [section6 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"subpages_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsSubpages) [screen addSection:section6];
	TGTableSection *section7 = [TGTableSection sectionWithIdentifier:@"twoSectionSets" header:nil footer:twoSectionFooter];
	section7.removeAction = ^(NSInteger value) { [weakSelf.bridge removeSet:value]; };
	section7.removeTitle = TGStr_Appearance_RemoveTheme();
	section7.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveSet:from to:to]; };
	for (id<TGStickersItem> item in content.setRows) {
	    [section7 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"twoSectionSets_%@", item.identifier] height:51 data:[TGTableStickerSetRowData dataWithSlot:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsTwoSectionSets) [screen addSection:section7];
	TGTableSection *section8 = [TGTableSection sectionWithIdentifier:@"archive" header:nil footer:archiveFooter];
	section8.loading = archiveLoading;
	section8.loadFailed = self.loadFailed;
	section8.loadingFooter = TGStr_Channel_NotificationLoading();
	section8.hasMore = archiveHasMore;
	section8.loadMoreAction = ^{ [weakSelf.bridge loadMoreArchive]; };
	section8.removeAction = ^(NSInteger value) { [weakSelf.bridge removeSet:value]; };
	section8.removeTitle = TGStr_Appearance_RemoveTheme();
	for (id<TGStickersItem> item in content.archiveRows) {
	    [section8 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"archive_%@", item.identifier] height:51 data:[TGTableStickerSetRowData dataWithSlot:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsArchive) [screen addSection:section8];
	TGTableSection *section9 = [TGTableSection sectionWithIdentifier:@"trending" header:nil footer:trendFooter];
	section9.loading = trendLoading;
	section9.loadFailed = self.loadFailed;
	section9.loadingFooter = TGStr_Channel_NotificationLoading();
	section9.hasMore = trendHasMore;
	section9.loadMoreAction = ^{ [weakSelf.bridge loadMoreTrending]; };
	for (id<TGStickersItem> item in content.trendRows) {
	    [section9 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"trending_%@", item.identifier] height:78 data:[TGTableStickerTrendRowData dataWithSlot:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsTrending) [screen addSection:section9];
	TGTableSection *section10 = [TGTableSection sectionWithIdentifier:@"stickers" header:nil footer:nil];
	section10.loading = gridLoading;
	section10.loadFailed = self.loadFailed;
	section10.loadingFooter = TGStr_Channel_NotificationLoading();
	for (id<TGStickersItem> item in content.tileRows) {
	    [section10 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"stickers_%@", item.identifier] height:78 data:[TGTableStickerTilesRowData dataWithSlot:item.data]]];
	}
	if (showsGrid) [screen addSection:section10];
	return screen;
}

@end
