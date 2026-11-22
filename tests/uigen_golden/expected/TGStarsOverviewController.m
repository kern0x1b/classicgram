#import "TGStarsOverviewController.h"
#import "TGStarsOverviewContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGStarsRowData.h"

@interface TGStarsOverviewController ()

@property (nonatomic, strong) id<TGStarsOverviewBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStarsOverviewController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStarsOverviewBridge>)bridge {
	__block __weak TGStarsOverviewController *controller = nil;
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
	__weak TGStarsOverviewController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStarsOverviewController *strongSelf = weakSelf;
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
	TGStarsOverviewContent *content = [self.bridge content];
	NSString *balanceFooter = [self.bridge balanceFooter];
	NSString *giftToolsFooter = [self.bridge giftToolsFooter];
	NSString *giftToolsHeader = [self.bridge giftToolsHeader];
	NSString *giftsFooter = [self.bridge giftsFooter];
	NSString *giftsHeader = [self.bridge giftsHeader];
	NSString *moreFooter = [self.bridge moreFooter];
	NSString *moreHeader = [self.bridge moreHeader];
	NSString *reloadTitle = [self.bridge reloadTitle];
	NSString *screenTitle = [self.bridge screenTitle];
	NSString *subscriptionsFooter = [self.bridge subscriptionsFooter];
	NSString *subscriptionsHeader = [self.bridge subscriptionsHeader];
	NSString *transactionsFooter = [self.bridge transactionsFooter];
	NSString *transactionsHeader = [self.bridge transactionsHeader];
	__weak TGStarsOverviewController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = reloadTitle;
	rightBarItem.action = ^{ [weakSelf.bridge reloadTapped]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:balanceFooter];
	for (id<TGStarsOverviewItem> item in content.balanceRows) {
	    [section1 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] height:(NSInteger)item.height data:[TGStarsRowData dataWithSlot:item.slot]]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:transactionsHeader footer:transactionsFooter];
	for (id<TGStarsOverviewItem> item in content.transactionRows) {
	    if (item.enabled) [section2 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.position] height:(NSInteger)item.height data:[TGStarsRowData dataWithSlot:item.slot]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.disabled) [section2 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.position] height:(NSInteger)item.height data:[TGStarsRowData dataWithSlot:item.slot]]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:subscriptionsHeader footer:subscriptionsFooter];
	for (id<TGStarsOverviewItem> item in content.subscriptionRows) {
	    [section3 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.position] height:(NSInteger)item.height data:[TGStarsRowData dataWithSlot:item.slot]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:giftsHeader footer:giftsFooter];
	for (id<TGStarsOverviewItem> item in content.giftRows) {
	    if (item.enabled) [section4 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.position] height:(NSInteger)item.height data:[TGStarsRowData dataWithSlot:item.slot]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.disabled) [section4 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.position] height:(NSInteger)item.height data:[TGStarsRowData dataWithSlot:item.slot]]];
	}
	[screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:giftToolsHeader footer:giftToolsFooter];
	for (id<TGStarsOverviewItem> item in content.giftToolRows) {
	    [section5 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section5_%lld", (long long)item.position] title:item.title detail:nil action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"section6" header:moreHeader footer:moreFooter];
	for (id<TGStarsOverviewItem> item in content.moreRows) {
	    if (item.disclosure) [section6 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section6_%lld", (long long)item.position] title:item.title detail:nil action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.destructive) [section6 addRow:[TGTableRow destructiveRowWithIdentifier:[NSString stringWithFormat:@"section6_%lld", (long long)item.position] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section6];
	return screen;
}

@end
