#import "TGStorageController.h"
#import "TGStorageContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableDiskUsageData.h"

@interface TGStorageController ()

@property (nonatomic, strong) id<TGStorageBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStorageController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStorageBridge>)bridge {
	__block __weak TGStorageController *controller = nil;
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
	__weak TGStorageController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStorageController *strongSelf = weakSelf;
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
	TGStorageContent *content = [self.bridge content];
	BOOL canClear = [self.bridge canClear];
	BOOL clearingDrafts = [self.bridge clearingDrafts];
	BOOL detailFailed = [self.bridge detailFailed];
	long long diskFree = [self.bridge diskFree];
	id diskTelegramBytes = [self.bridge diskTelegramBytes];
	long long diskTotal = [self.bridge diskTotal];
	NSString *downloadsDetailText = [self.bridge downloadsDetailText];
	NSString *filesText = [self.bridge filesText];
	NSString *freeText = [self.bridge freeText];
	BOOL hasOverview = [self.bridge hasOverview];
	BOOL isBusy = [self.bridge isBusy];
	BOOL isWorking = [self.bridge isWorking];
	NSString *keepMediaText = [self.bridge keepMediaText];
	NSString *maxCacheText = [self.bridge maxCacheText];
	BOOL policyEnabled = [self.bridge policyEnabled];
	BOOL showsChatSection = [self.bridge showsChatSection];
	BOOL showsRetry = [self.bridge showsRetry];
	BOOL showsStatistics = [self.bridge showsStatistics];
	NSString *sizeText = [self.bridge sizeText];
	BOOL statisticsFailed = [self.bridge statisticsFailed];
	NSString *totalText = [self.bridge totalText];
	__weak TGStorageController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Cache_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"summary" header:TGStr_Cache_Title() footer:nil];
	section1.headerSlotData = [TGTableDiskUsageData dataWithTotal:diskTotal free:diskFree telegramBytes:diskTelegramBytes];
	section1.headerSlotHeight = 18;
	section1.loading = !self.loaded && !self.loadFailed;
	section1.loadFailed = statisticsFailed;
	section1.loadFailedFooter = TGStr_Stats_LoadFailed();
	if (showsStatistics) [section1 addRow:[[TGTableRow valueRowWithIdentifier:@"summary.size" title:TGStr_Storage_SizeOnDisk() detail:sizeText copyable:NO] busyWhen:isBusy]];
	if (showsStatistics) [section1 addRow:[[TGTableRow valueRowWithIdentifier:@"summary.files" title:TGStr_PeerInfo_PaneFiles() detail:filesText copyable:NO] busyWhen:isBusy]];
	if (hasOverview) [section1 addRow:[TGTableRow valueRowWithIdentifier:@"summary.total" title:TGStr_Checkout_TotalAmount() detail:totalText copyable:NO]];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"summary.free" title:TGStr_ClearCache_StorageFree() detail:freeText copyable:NO]];
	if (showsRetry) [section1 addRow:[TGTableRow actionRowWithIdentifier:@"summary.retry" title:TGStr_Common_Retry() enabled:YES action:^{ [weakSelf.bridge retryPressed]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"types" header:TGStr_Cache_ByTypeHeader() footer:nil];
	section2.loading = !self.loaded && !self.loadFailed;
	section2.loadFailed = detailFailed;
	section2.loadFailedFooter = TGStr_Stats_LoadFailed();
	for (id<TGStorageItem> item in content.typeRows) {
	    if (item.isIndexing) [section2 addRow:[[[TGTableRow valueRowWithIdentifier:@"types.indexing" title:item.title detail:item.detail copyable:NO] busyWhen:YES] withTitleTone:TGTableRowToneDisabled]];
	    if (item.isEmpty) [section2 addRow:[[TGTableRow valueRowWithIdentifier:@"types.empty" title:item.title detail:item.detail copyable:NO] withTitleTone:TGTableRowToneDisabled]];
	    if (item.isEntry) [section2 addRow:[[TGTableRow valueRowWithIdentifier:@"types.entry" title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isPlain) [section2 addRow:[TGTableRow valueRowWithIdentifier:@"types.plain" title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"chats" header:TGStr_Cache_ByChatHeader() footer:nil];
	section3.loading = !self.loaded && !self.loadFailed;
	section3.loadFailed = detailFailed;
	section3.loadFailedFooter = TGStr_Stats_LoadFailed();
	for (id<TGStorageItem> item in content.chatRows) {
	    if (item.isIndexing) [section3 addRow:[[[TGTableRow valueRowWithIdentifier:@"chats.indexing" title:item.title detail:item.detail copyable:NO] busyWhen:YES] withTitleTone:TGTableRowToneDisabled]];
	    if (item.isDisclosure) [section3 addRow:[TGTableRow disclosureRowWithIdentifier:@"chats.entry" title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsChatSection) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"policy" header:TGStr_Cache_LimitsHeader() footer:nil];
	[section4 addRow:[[[TGTableRow valueRowWithIdentifier:@"policy.keep_media" title:TGStr_Cache_KeepMedia() detail:keepMediaText copyable:NO] tappedWith:^{ [weakSelf.bridge keepMediaPressed]; [weakSelf refreshScreen]; }] enabledWhen:policyEnabled]];
	[section4 addRow:[[[TGTableRow valueRowWithIdentifier:@"policy.max_cache" title:TGStr_Cache_MaximumCacheSize() detail:maxCacheText copyable:NO] tappedWith:^{ [weakSelf.bridge maxCachePressed]; [weakSelf refreshScreen]; }] enabledWhen:policyEnabled]];
	[screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"downloads" header:TGStr_Cache_DownloadsHeader() footer:nil];
	[section5 addRow:[TGTableRow disclosureRowWithIdentifier:@"downloads.entry" title:TGStr_DownloadList_ClearAlertTitle() detail:downloadsDetailText action:^{ [weakSelf.bridge openDownloads]; [weakSelf refreshScreen]; }]];
	[screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"clear" header:TGStr_Cache_ClearNone() footer:nil];
	for (id<TGStorageItem> item in content.clearRows) {
	    if (item.isFileActive) [section6 addRow:[[[[[TGTableRow valueRowWithIdentifier:@"clear.file" title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] enabledWhen:canClear] busyWhen:isWorking] withTitleTone:TGTableRowToneDestructive]];
	    if (item.isFileInactive) [section6 addRow:[[[[TGTableRow valueRowWithIdentifier:@"clear.fileOff" title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] enabledWhen:canClear] busyWhen:isWorking]];
	    if (item.isDrafts) [section6 addRow:[[[[TGTableRow valueRowWithIdentifier:@"clear.drafts" title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] busyWhen:clearingDrafts] withTitleTone:TGTableRowToneDestructive]];
	}
	[screen addSection:section6];
	TGTableSection *section7 = [TGTableSection sectionWithIdentifier:@"everything" header:nil footer:TGStr_Cache_ClearedMediaFooter()];
	[section7 overrideUntitledHeaderHeight:14];
	[section7 addRow:[TGTableRow destructiveRowWithIdentifier:@"everything.clear_all" title:TGStr_StorageManagement_ClearAll() enabled:canClear action:^{ [weakSelf.bridge clearEverythingPressed]; [weakSelf refreshScreen]; }]];
	[screen addSection:section7];
	return screen;
}

@end
