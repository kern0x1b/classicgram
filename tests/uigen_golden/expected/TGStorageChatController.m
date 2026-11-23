#import "TGStorageChatController.h"
#import "TGStorageChatContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStorageChatController ()

@property (nonatomic, strong) id<TGStorageChatBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStorageChatController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStorageChatBridge>)bridge {
	__block __weak TGStorageChatController *controller = nil;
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
	__weak TGStorageChatController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStorageChatController *strongSelf = weakSelf;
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
	TGStorageChatContent *content = [self.bridge content];
	BOOL cacheIsLoading = [self.bridge cacheIsLoading];
	BOOL cacheLoadFailed = [self.bridge cacheLoadFailed];
	BOOL canClear = [self.bridge canClear];
	NSString *fileCountText = [self.bridge fileCountText];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsStatistics = [self.bridge showsStatistics];
	NSString *sizeText = [self.bridge sizeText];
	__weak TGStorageChatController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Storage_CachedInThisChat() footer:nil];
	section1.loading = !self.loaded && !self.loadFailed;
	section1.loadFailed = cacheLoadFailed;
	section1.loadFailedFooter = TGStr_Stats_LoadFailed();
	if (showsStatistics) [section1 addRow:[TGTableRow valueRowWithIdentifier:@"section1_row1" title:TGStr_Storage_SizeOnDisk() detail:sizeText copyable:NO]];
	if (showsStatistics) [section1 addRow:[TGTableRow valueRowWithIdentifier:@"section1_row2" title:TGStr_PeerInfo_PaneFiles() detail:fileCountText copyable:NO]];
	if (cacheLoadFailed) [section1 addRow:[TGTableRow actionRowWithIdentifier:@"section1_row3" title:TGStr_Common_Retry() enabled:YES action:^{ [weakSelf.bridge retryPressed]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Cache_ByTypeHeader() footer:nil];
	section2.loading = cacheIsLoading;
	section2.loadFailed = cacheLoadFailed;
	section2.loadingFooter = TGStr_Channel_NotificationLoading();
	section2.loadFailedFooter = TGStr_Stats_LoadFailed();
	section2.emptyFooter = TGStr_Storage_NoCachedMedia();
	for (id<TGStorageChatItem> item in content.typeRows) {
	    [section2 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 overrideUntitledHeaderHeight:14];
	[section3 addRow:[TGTableRow destructiveRowWithIdentifier:@"section3_row1" title:TGStr_Conversation_ClearCache() enabled:canClear action:^{ [weakSelf.screen confirmWithTitle:nil message:TGStr_ClearCache_Description() button:TGStr_Conversation_ClearCache() perform:^{ [weakSelf.bridge clearCacheWithCompletion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyReload failurePolicy:TGTableRequestPolicyReload errorText:nil]; }]; }]; }]];
	[screen addSection:section3];
	return screen;
}

@end
