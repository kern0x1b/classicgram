#import "TGStorageDownloadsController.h"
#import "TGStorageDownloadsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStorageDownloadsController ()

@property (nonatomic, strong) id<TGStorageDownloadsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStorageDownloadsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStorageDownloadsBridge>)bridge {
	__block __weak TGStorageDownloadsController *controller = nil;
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
	__weak TGStorageDownloadsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStorageDownloadsController *strongSelf = weakSelf;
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
	TGStorageDownloadsContent *content = [self.bridge content];
	__weak TGStorageDownloadsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:content.screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = content.pauseAllTitle;
	rightBarItem.action = ^{ [weakSelf.bridge pauseAllTapped]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = content.canPauseAll;
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:content.downloadsHeader footer:nil];
	section1.loading = content.isLoading;
	section1.loadFailed = content.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Stats_LoadFailed();
	section1.emptyFooter = TGStr_Storage_NothingDownloaded();
	section1.hasMore = content.showsLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreDownloads]; };
	for (id<TGStorageDownloadsItem> item in content.entryRows) {
	    [section1 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.rowId] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleRegular16 detailLines:1 disclosed:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 overrideUntitledHeaderHeight:14];
	[section2 addRow:[TGTableRow actionRowWithIdentifier:@"section2_row1" title:TGStr_Common_Retry() enabled:YES action:^{ [weakSelf.bridge retryPressed]; [weakSelf refreshScreen]; }]];
	if (content.loadFailed) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 overrideUntitledHeaderHeight:14];
	for (id<TGStorageDownloadsItem> item in content.clearRows) {
	    [section3 addRow:[TGTableRow destructiveRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.rowId] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (content.hasEntries) [screen addSection:section3];
	return screen;
}

@end
