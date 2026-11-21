#import "TGDataUsageController.h"
#import "TGDataUsageContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGDataUsageController ()

@property (nonatomic, strong) id<TGDataUsageBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGDataUsageController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGDataUsageBridge>)bridge {
	__block __weak TGDataUsageController *controller = nil;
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
	__weak TGDataUsageController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGDataUsageController *strongSelf = weakSelf;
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
	TGDataUsageContent *content = [self.bridge content];
	BOOL hasUsage = [self.bridge hasUsage];
	BOOL isUsageLoading = [self.bridge isUsageLoading];
	BOOL loadFailed = [self.bridge loadFailed];
	NSString *resetFooter = [self.bridge resetFooter];
	NSString *resetResultText = [self.bridge resetResultText];
	__weak TGDataUsageController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_DataUsage_Header() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Stats_Total() footer:nil];
	section1.loading = isUsageLoading;
	section1.loadFailed = loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Stats_LoadFailed();
	for (id<TGDataUsageItem> item in content.totalRows) {
	    [section1 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 overrideUntitledHeaderHeight:14];
	[section2 addRow:[TGTableRow actionRowWithIdentifier:@"section2_row1" title:TGStr_Common_Retry() enabled:YES action:^{ [weakSelf.bridge retryPressed]; [weakSelf refreshScreen]; }]];
	if (loadFailed) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_StorageManagement_TabMedia() footer:nil];
	for (id<TGDataUsageItem> item in content.mediaRows) {
	    [section3 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	}
	if (hasUsage) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:TGStr_Calls_TabTitle() footer:TGStr_DataUsage_CallsSectionFooter()];
	for (id<TGDataUsageItem> item in content.callRows) {
	    [section4 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	}
	if (hasUsage) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:nil footer:resetFooter];
	[section5 addRow:[TGTableRow destructiveRowWithIdentifier:@"section5_row1" title:TGStr_NetworkUsageSettings_ResetStats() enabled:YES action:^{ [weakSelf.screen confirmWithTitle:TGStr_NetworkUsageSettings_ResetStats() message:TGStr_NetworkUsageSettings_ResetStatsConfirmation() button:TGStr_Notifications_Reset() perform:^{ [weakSelf.bridge resetUsageWithCompletion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyReload failurePolicy:TGTableRequestPolicyAlert errorText:resetResultText]; }]; }]; }]];
	if (hasUsage) [screen addSection:section5];
	return screen;
}

@end
