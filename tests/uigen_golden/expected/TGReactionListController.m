#import "TGReactionListController.h"
#import "TGReactionListContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGReactionRowData.h"

@interface TGReactionListController ()

@property (nonatomic, strong) id<TGReactionListBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGReactionListController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGReactionListBridge>)bridge {
	__block __weak TGReactionListController *controller = nil;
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
	__weak TGReactionListController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGReactionListController *strongSelf = weakSelf;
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
	TGReactionListContent *content = [self.bridge content];
	NSArray *filterTitles = [self.bridge filterTitles];
	BOOL hasMoreRows = [self.bridge hasMoreRows];
	BOOL isLoading = [self.bridge isLoading];
	NSString *reactorsTitle = [self.bridge reactorsTitle];
	NSInteger selectedFilterIndex = [self.bridge selectedFilterIndex];
	__weak TGReactionListController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:reactorsTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf.bridge close]; [weakSelf refreshScreen]; };
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	screen.segmentedTitles = filterTitles;
	screen.segmentedSelected = selectedFilterIndex;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectFilter:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundPlate;
	screen.segmentedBarInset = 8;
	screen.segmentedShownAbove = 2;
	screen.segmentedStyle = TGSegmentedStyleButtonGroup;
	screen.segmentedTouchDown = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = isLoading;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.emptyFooter = TGStr_ReactionPicker_NobodyHasReactedYet();
	section1.hasMore = hasMoreRows;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreRows]; };
	for (id<TGReactionListItem> item in content.reactors) {
	    [section1 addRow:[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] height:51 data:[TGReactionRowData dataWithName:item.name emoji:item.emoji senderId:item.senderId photo:item.photo]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end
