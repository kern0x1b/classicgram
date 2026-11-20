#import "TGWebBrowserSettingsController.h"
#import "TGWebBrowserSettingsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGWebBrowserSettingsController ()

@property (nonatomic, strong) id<TGWebBrowserSettingsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGWebBrowserSettingsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGWebBrowserSettingsBridge>)bridge {
	__block __weak TGWebBrowserSettingsController *controller = nil;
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
	__weak TGWebBrowserSettingsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGWebBrowserSettingsController *strongSelf = weakSelf;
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
	TGWebBrowserSettingsContent *content = [self.bridge content];
	NSString *externalHeader = [self.bridge externalHeader];
	BOOL hasExceptions = [self.bridge hasExceptions];
	NSString *inAppFooter = [self.bridge inAppFooter];
	NSString *inAppHeader = [self.bridge inAppHeader];
	BOOL opensLinksExternally = [self.bridge opensLinksExternally];
	__weak TGWebBrowserSettingsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_WebBrowser_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_WebBrowser_OpenLinksInfo()];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"section1_row1" title:TGStr_WebBrowser_OpenLinksIn_Title() on:opensLinksExternally changed:^(BOOL on) { [weakSelf.bridge setOpensLinksExternally:on completion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:(TGTableRequestPolicyReload | TGTableRequestPolicyAlert) errorText:TGStr_Privacy_TheSettingCouldNotBeChanged()]; }]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:inAppHeader footer:inAppFooter];
	for (id<TGWebBrowserSettingsItem> item in content.inAppRows) {
	    [section2 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] removableWhen:YES title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:externalHeader footer:nil];
	for (id<TGWebBrowserSettingsItem> item in content.externalRows) {
	    [section3 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] removableWhen:YES title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:nil];
	[section4 addRow:[TGTableRow linkRowWithIdentifier:@"section4_row1" title:TGStr_WebBrowser_Exceptions_AddException() tone:TGTableRowToneInfo action:^{ [weakSelf.bridge addException]; [weakSelf refreshScreen]; }]];
	if (hasExceptions) [section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"section4_row2" title:TGStr_WebBrowser_Exceptions_DeleteAll() enabled:YES action:^{ [weakSelf.bridge deleteAllExceptions]; [weakSelf refreshScreen]; }]];
	[screen addSection:section4];
	return screen;
}

@end
