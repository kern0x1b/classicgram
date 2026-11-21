#import "TGDataController.h"
#import "TGDataContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGDataController ()

@property (nonatomic, strong) id<TGDataBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGDataController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGDataBridge>)bridge {
	__block __weak TGDataController *controller = nil;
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
	__weak TGDataController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGDataController *strongSelf = weakSelf;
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
	TGDataContent *content = [self.bridge content];
	BOOL dataSaver = [self.bridge dataSaver];
	BOOL topChatsLoaded = [self.bridge topChatsLoaded];
	__weak TGDataController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_ChatSettings() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"main" header:nil footer:TGStr_Settings_DataSaverFooter()];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"cache" title:TGStr_ChatSettings_Cache() detail:nil action:^{ [weakSelf.bridge openCache]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"data_usage" title:TGStr_DataUsage_Header() detail:nil action:^{ [weakSelf.bridge openDataUsage]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"auto_download" title:TGStr_ChatSettings_AutoDownloadEnabled() detail:nil action:^{ [weakSelf.bridge openAutoDownload]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"autosave" title:TGStr_Preview_SaveToCameraRoll() detail:nil action:^{ [weakSelf.bridge openAutosave]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"device" title:TGStr_Settings_DeviceInformation() detail:nil action:^{ [weakSelf.bridge openDevice]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"web_browser" title:TGStr_WebBrowser_Title() detail:nil action:^{ [weakSelf.bridge openWebBrowser]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"data_saver" title:TGStr_Settings_DataSaver() on:dataSaver changed:^(BOOL on) { [weakSelf.bridge setDataSaver:on]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"privacy" header:TGStr_ChatSettings_ContactsAndLinksSection() footer:TGStr_ChatSettings_SyncContactsSectionFooter()];
	for (id<TGDataItem> item in content.privacyRows) {
	    if (item.isTopPeers) [section2 addRow:[[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"privacy_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] enabledWhen:topChatsLoaded]];
	    if (item.isSwitch) [section2 addRow:[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"privacy_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	    if (item.isReset) [section2 addRow:[TGTableRow destructiveRowWithIdentifier:[NSString stringWithFormat:@"privacy_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.screen confirmWithTitle:nil message:TGStr_Privacy_ContactsResetConfirmation() button:TGStr_Privacy_ContactsReset() perform:^{ [weakSelf.bridge deleteSyncedContactsWithCompletion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:TGTableRequestPolicyNone errorText:nil]; }]; }]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"archive" header:TGStr_ChatList_Archive() footer:nil];
	for (id<TGDataItem> item in content.archiveRows) {
	    [section3 addRow:[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"archive_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"clear" header:nil footer:nil];
	[section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"clear_cache" title:TGStr_Cache_ClearCache() enabled:YES action:^{ [weakSelf.screen confirmWithTitle:TGStr_Cache_ClearCache() message:TGStr_ClearCache_Description() button:TGStr_WebSearch_RecentSectionClear() perform:^{ [weakSelf.bridge clearDatabaseWithCompletion:^(BOOL success, NSString *message) { [weakSelf.screen presentResultWithTitle:TGStr_Cache_Title() message:message]; [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:TGTableRequestPolicyNone errorText:nil]; }]; }]; }]];
	[screen addSection:section4];
	return screen;
}

@end
