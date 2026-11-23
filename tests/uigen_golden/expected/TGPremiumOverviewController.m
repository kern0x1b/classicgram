#import "TGPremiumOverviewController.h"
#import "TGPremiumOverviewContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPremiumOverviewController ()

@property (nonatomic, strong) id<TGPremiumOverviewBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPremiumOverviewController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPremiumOverviewBridge>)bridge {
	__block __weak TGPremiumOverviewController *controller = nil;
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
	__weak TGPremiumOverviewController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPremiumOverviewController *strongSelf = weakSelf;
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
	TGPremiumOverviewContent *content = [self.bridge content];
	NSString *accountFooter = [self.bridge accountFooter];
	NSString *boostsFooter = [self.bridge boostsFooter];
	NSString *featuresFooter = [self.bridge featuresFooter];
	__weak TGPremiumOverviewController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_Premium() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_WebBrowser_Reload();
	rightBarItem.action = ^{ [weakSelf.bridge reloadTapped]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Premium_SectionThisAccount() footer:accountFooter];
	for (id<TGPremiumOverviewItem> item in content.accountRows) {
	    if (item.isLoading) [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO]];
	    if (item.isPlainValue) [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Premium_SectionLimits() footer:nil];
	for (id<TGPremiumOverviewItem> item in content.limitRows) {
	    if (item.isLoading) [section2 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO]];
	    if (item.isActionValue) [section2 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_Premium_SectionFeatures() footer:featuresFooter];
	for (id<TGPremiumOverviewItem> item in content.featureRows) {
	    if (item.isLoading) [section3 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO]];
	    if (item.isDisabledSubtitle) [section3 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title subtitle:item.detail action:nil]];
	    if (item.isActionSubtitle) [section3 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isDisclosure) [section3 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:TGStr_Premium_SectionBoosts() footer:boostsFooter];
	for (id<TGPremiumOverviewItem> item in content.boostRows) {
	    if (item.isLoading) [section4 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO]];
	    if (item.isDisclosure) [section4 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:TGStr_Premium_SectionGiftCode() footer:TGStr_Premium_PremiumCannotBeBoughtHere()];
	for (id<TGPremiumOverviewItem> item in content.giftCodeRows) {
	    if (item.isDisclosure) [section5 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section5_%lld", (long long)item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section5];
	return screen;
}

@end
