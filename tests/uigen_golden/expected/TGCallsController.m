#import "TGCallsController.h"
#import "TGCallsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGCallsItem.h"

@interface TGCallsController ()

@property (nonatomic, strong) id<TGCallsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGCallsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGCallsBridge>)bridge {
	__block __weak TGCallsController *controller = nil;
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
	__weak TGCallsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGCallsController *strongSelf = weakSelf;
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
	TGCallsContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	NSString *clearTitle = [self.bridge clearTitle];
	BOOL didFail = [self.bridge didFail];
	NSString *emptyText = [self.bridge emptyText];
	BOOL hasCalls = [self.bridge hasCalls];
	BOOL isLoading = [self.bridge isLoading];
	BOOL isTabRoot = [self.bridge isTabRoot];
	NSInteger modeIndex = [self.bridge modeIndex];
	NSArray *modeTitles = [self.bridge modeTitles];
	NSString *rightTitle = [self.bridge rightTitle];
	__weak TGCallsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Calls_TabTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = clearTitle;
	leftBarItem.action = ^{ [weakSelf.bridge clearHistoryTapped]; [weakSelf refreshScreen]; };
	leftBarItem.enabled = hasCalls;
	leftBarItem.hidden = !(isTabRoot);
	screen.leftBarItems = @[ leftBarItem ];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = rightTitle;
	rightBarItem.action = ^{ [weakSelf.bridge rightPressed]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	screen.segmentedTitles = modeTitles;
	screen.segmentedSelected = modeIndex;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectMode:value]; };
	screen.segmentedInTop = YES;
	screen.segmentedStyle = TGSegmentedStyleButtonGroup;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = isLoading;
	section1.loadFailed = didFail;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Calls_HistoryLoadFailed();
	section1.emptyFooter = emptyText;
	section1.hasMore = canLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMore]; };
	for (id<TGCallsItem> item in content.groups) {
	    [section1 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] height:51 data:[TGCallsItem itemWithGroup:item.group photo:item.photo]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end
