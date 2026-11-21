#import "TGSearchController.h"
#import "TGSearchContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGChipsStrip.h"
#import "TGTitledButton.h"
#import "TGBarSlot.h"
#import "TGSearchCategoryHeaderData.h"
#import "TGSearchResultItem.h"

@interface TGSearchController ()

@property (nonatomic, strong) id<TGSearchBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGSearchController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSearchBridge>)bridge {
	__block __weak TGSearchController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGSearchController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSearchController *strongSelf = weakSelf;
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
	TGSearchContent *content = [self.bridge content];
	NSArray *chatTitles = [self.bridge chatTitles];
	NSInteger chatType = [self.bridge chatTypeIndex];
	BOOL chatTypesVisible = [self.bridge chatTypesVisible];
	NSInteger filterHeight = [self.bridge filterHeight];
	BOOL filterVisible = [self.bridge filterVisible];
	BOOL hasMore = [self.bridge hasMore];
	BOOL hasTags = [self.bridge hasTags];
	NSString *placeholder = [self.bridge searchPlaceholder];
	BOOL scoped = [self.bridge isScoped];
	NSString *scopeTitle = [self.bridge scopeTitle];
	NSArray *segments = [self.bridge scopeSegments];
	NSInteger selected = [self.bridge scopeIndex];
	BOOL senderSelected = [self.bridge senderSelected];
	NSString *senderTitle = [self.bridge senderTitle];
	NSString *sheetTitle = [self.bridge sheetTitle];
	BOOL showSender = [self.bridge showSender];
	NSString *status = [self.bridge searchStatusText];
	__weak TGSearchController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Common_Search() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Cancel();
	rightBarItem.action = ^{ [weakSelf.bridge cancel]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	screen.searchPlaceholder = placeholder;
	screen.searchStatus = status;
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchTextChanged:text]; };
	screen.segmentedTitles = segments;
	screen.segmentedSelected = selected;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectScope:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundScope;
	screen.segmentedBarInset = 6;
	screen.segmentedStyle = TGSegmentedStyleScopePlates;
	screen.segmentedDivided = YES;
	screen.segmentedTouchDown = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	TGBarSlotData *barData1 = [TGBarSlotData barWithHeight:(CGFloat)filterHeight];
	TGChipBarItem *barData1Chip1 = [barData1 addChips];
	NSMutableArray *barData1Chip1Chips = [NSMutableArray array];
	for (NSInteger barData1Chip1Index = 0; barData1Chip1Index < (NSInteger)chatTitles.count; barData1Chip1Index++) {
	    [barData1Chip1Chips addObject:[TGChip chipWithTitle:chatTitles[barData1Chip1Index] image:nil selected:(barData1Chip1Index == chatType)]];
	}
	barData1Chip1.chips = barData1Chip1Chips;
	barData1Chip1.action = ^(NSInteger value) { [weakSelf.bridge selectChatType:value]; };
	barData1Chip1.hidden = !(chatTypesVisible);
	TGChipBarItem *barData1Chip2 = [barData1 addChips];
	NSMutableArray *barData1Chip2Chips = [NSMutableArray array];
	for (id<TGSearchItem> item in content.tags) {
	    [barData1Chip2Chips addObject:[TGChip chipWithTitle:item.title image:(UIImage *)item.image selected:item.selected]];
	}
	barData1Chip2.chips = barData1Chip2Chips;
	barData1Chip2.action = ^(NSInteger value) { [weakSelf.bridge selectTag:value]; };
	barData1Chip2.hidden = !(hasTags);
	TGButtonBarItem *barData1Button1 = [barData1 addButton];
	barData1Button1.title = scopeTitle;
	barData1Button1.selected = scoped;
	barData1Button1.action = ^{ [weakSelf.bridge leaveScope]; [weakSelf refreshScreen]; };
	barData1Button1.hidden = !(scoped);
	TGButtonBarItem *barData1Button2 = [barData1 addButton];
	barData1Button2.title = senderTitle;
	barData1Button2.selected = senderSelected;
	barData1Button2.action = ^{ [weakSelf.bridge senderTapped]; [weakSelf refreshScreen]; };
	barData1Button2.hidden = !(showSender);
	barData1Button2.sheetAction = ^(UIView *fromView) { [weakSelf.bridge senderOptionsWithCompletion:^(NSArray *titles) { [[TGTableKit environment] presentChoiceWithTitle:sheetTitle titles:titles target:fromView fromRect:fromView.bounds inView:fromView selected:^(NSInteger index) { [weakSelf.bridge applySender:index]; }]; }]; };
	section1.headerSlotData = barData1;
	section1.headerSlotHeight = barData1.height;
	if (filterVisible) [screen addSection:section1];
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGSearchItem> item in content.rows) {
	    if (listSection == nil || ![item.sectionTitle isEqualToString:listTitle]) {
	        listTitle = item.sectionTitle;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:nil footer:nil];
	        if (listTitle.length > 0) {
	            listSection.headerSlotData = [TGSearchCategoryHeaderData dataWithTitle:item.sectionTitle first:item.first clearable:item.clearable];
	            listSection.headerSlotHeight = 25;
	        }
	        [screen addSection:listSection];
	    }
	    if (item.isMessage) [listSection addRow:[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.rowId] height:73 data:[TGSearchResultItem dataWithItem:item.row]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.generic) [listSection addRow:[[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.rowId] height:51 data:[TGSearchResultItem dataWithItem:item.row]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:item.removable title:TGStr_Appearance_RemoveTheme() action:^{ [weakSelf.bridge removeItem:item]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	if (listSection != nil) {
	    listSection.hasMore = hasMore;
	    listSection.loadMoreAction = ^{ [weakSelf.bridge loadMore]; };
	}
	return screen;
}

@end
