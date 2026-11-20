#import "TGAutosaveController.h"
#import "TGAutosaveContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGAutosaveController ()

@property (nonatomic, strong) id<TGAutosaveBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGAutosaveController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGAutosaveBridge>)bridge {
	__block __weak TGAutosaveController *controller = nil;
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
	__weak TGAutosaveController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGAutosaveController *strongSelf = weakSelf;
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
	TGAutosaveContent *content = [self.bridge content];
	BOOL autosaveFailed = [self.bridge autosaveFailed];
	BOOL isLoading = [self.bridge isLoading];
	__weak TGAutosaveController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Preview_SaveToCameraRoll() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_ChatSettings_PrivateChats() footer:nil];
	section1.loading = isLoading;
	section1.loadFailed = autosaveFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Stats_LoadFailed();
	for (id<TGAutosaveItem> item in content.privateRows) {
	    [section1 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_ChatSettings_Groups() footer:nil];
	section2.loading = isLoading;
	section2.loadFailed = autosaveFailed;
	section2.loadingFooter = TGStr_Channel_NotificationLoading();
	section2.loadFailedFooter = TGStr_Stats_LoadFailed();
	for (id<TGAutosaveItem> item in content.groupRows) {
	    [section2 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_AutoDownloadSettings_Channels() footer:nil];
	section3.loading = isLoading;
	section3.loadFailed = autosaveFailed;
	section3.loadingFooter = TGStr_Channel_NotificationLoading();
	section3.loadFailedFooter = TGStr_Stats_LoadFailed();
	for (id<TGAutosaveItem> item in content.channelRows) {
	    [section3 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:nil];
	[section4 overrideUntitledHeaderHeight:14];
	[section4 addRow:[TGTableRow actionRowWithIdentifier:@"section4_row1" title:TGStr_Common_Retry() enabled:YES action:^{ [weakSelf.bridge retryPressed]; [weakSelf refreshScreen]; }]];
	if (autosaveFailed) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:TGStr_Notifications_ExceptionsTitle() footer:TGStr_Autosave_ExceptionsSectionFooter()];
	for (id<TGAutosaveItem> item in content.exceptionRows) {
	    if (item.isPlaceholder) [section5 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section5_%@", item.identifier] title:item.title detail:@"" copyable:NO] withTitleTone:TGTableRowToneMuted]];
	    if (item.isException) [section5 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section5_%@", item.identifier] title:item.title subtitle:item.detail action:nil] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	}
	[screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"section6" header:nil footer:TGStr_Autosave_CameraRollSectionFooter()];
	[section6 addRow:[TGTableRow destructiveRowWithIdentifier:@"section6_row1" title:TGStr_Autosave_DeleteAllExceptions() enabled:YES action:^{ [weakSelf.bridge confirmClearAutosaveExceptions]; [weakSelf refreshScreen]; }]];
	[screen addSection:section6];
	return screen;
}

@end
