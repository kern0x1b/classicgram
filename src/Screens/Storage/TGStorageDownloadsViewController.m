#import "TGStorageDownloadsViewController.h"
#import "TGStorageDownloadsScreenBridge.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStorageService.h"
#import "TGStorageInternal.h"
#import "TGStorageDownloadsText.h"
#import "TGStorageDownloadEntry.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"

enum {
	TGStorageDownloadActionCancel = 1,
	TGStorageDownloadActionDelete,
	TGStorageDownloadActionRemove
};

enum {
	TGStorageDownloadSheetItem = 3401,
	TGStorageDownloadSheetClear
};

@interface TGStorageDownloadsViewController ()
@property (nonatomic, strong) TGStorageDownloadsScreenBridge *source;
@property (nonatomic, strong) NSMutableArray *pendingActions;
@property (nonatomic, assign) NSInteger pendingIndex;
@property (nonatomic, strong) id downloadsObserverToken;
@property (nonatomic, strong) id fileStateObserverToken;
@end

@implementation TGStorageDownloadsViewController

- (instancetype)init {
	TGStorageDownloadsScreenBridge *source = [[TGStorageDownloadsScreenBridge alloc] init];
	self = [super initWithBridge:source];
	if (!self)
		return nil;
	_source = source;
	_pendingIndex = -1;
	__weak typeof(self) weakSelf = self;
	source.onChange = ^{
		[weakSelf refreshScreen];
	};
	source.onEntryTapped = ^(NSInteger index) {
		[weakSelf presentSheetForIndex:index];
	};
	source.onClearTapped = ^{
		[weakSelf presentClearSheet];
	};
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self installDownloadObservers];
}

- (void)installDownloadObservers {
	if (self.downloadsObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.downloadsObserverToken = [TGDownloadsDidChange observeOnMainQueue:^{
		[weakSelf.source reloadSoon];
	}];
	self.fileStateObserverToken = [TGFileStateDidChange observeOnMainQueue:^(TGFileStateDidChangePayload *payload) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int32_t fileId = (int32_t)payload.fileId;
		if (TGStorageDownloadsListShowsFileId(strongSelf.source.entries, fileId))
			[strongSelf.source reloadSoon];
	}];
}

- (void)dealloc {
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	if (_downloadsObserverToken)
		[centre removeObserver:_downloadsObserverToken];
	if (_fileStateObserverToken)
		[centre removeObserver:_fileStateObserverToken];
}

- (void)presentSheetForIndex:(NSInteger)index {
	TGStorageDownloadEntry *entry = [self.source entryAtIndex:index];

	self.pendingIndex = index;
	NSArray *titles;
	NSArray *actions;
	NSInteger destructiveIndex;
	if (!entry.isComplete) {
		titles = @[ TGStr_DownloadList_CancelDownloading(),
			TGStr_DownloadList_RemoveFileAlertRemove() ];
		actions = @[ @(TGStorageDownloadActionCancel), @(TGStorageDownloadActionRemove) ];
		destructiveIndex = 0;
	} else {
		titles = @[ TGStr_DownloadList_DeleteFromCache(),
			TGStr_DownloadList_RemoveFileAlertRemove() ];
		actions = @[ @(TGStorageDownloadActionDelete), @(TGStorageDownloadActionRemove) ];
		destructiveIndex = 0;
	}
	self.pendingActions = [actions mutableCopy];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:[self.source titleForEntry:entry]
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:destructiveIndex
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = TGStorageDownloadSheetItem;
	[sheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:index inSection:0]]
					inView:self.tableView];
}

- (void)presentClearSheet {
	self.pendingIndex = -1;
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	NSString *heading = [NSString stringWithFormat:@"%@\n\n%@",
		TGStr_DownloadList_ClearAlertTitle(),
		TGStr_DownloadList_ClearAlertText()];
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:heading
					  delegate:self
				   otherTitles:@[ TGStr_DownloadList_OptionManageDeviceStorage(),
					   TGStr_DownloadList_ClearDownloadList() ]
			  destructiveIndex:1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = TGStorageDownloadSheetClear;
	[sheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]]
					inView:self.tableView];
}

- (void)actionSheet:(UIActionSheet *)actionSheet
	clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == actionSheet.cancelButtonIndex)
		return;

	if (actionSheet.tag == TGStorageDownloadSheetClear) {
		if (buttonIndex == 0) {
			[self.navigationController popViewControllerAnimated:YES];
			return;
		}
		[TGStorageService clearDownloadsOnlyActive:NO
									 onlyCompleted:YES
								   deleteFromCache:NO];
		[self.source reloadSoon];
		if (self.didChange)
			self.didChange();
		return;
	}

	if (actionSheet.tag != TGStorageDownloadSheetItem)
		return;
	NSArray *entries = self.source.entries;
	if (self.pendingIndex < 0 || self.pendingIndex >= (NSInteger)entries.count)
		return;
	if (buttonIndex < 0 || buttonIndex >= (NSInteger)self.pendingActions.count)
		return;

	NSInteger index = self.pendingIndex;
	TGStorageDownloadEntry *entry = [entries objectAtIndex:index];
	int32_t fileId = entry.fileId;
	NSInteger action = [[self.pendingActions objectAtIndex:buttonIndex] integerValue];
	self.pendingIndex = -1;

	switch (action) {
		case TGStorageDownloadActionCancel:
			[TGStorageService cancelDownloadFile:fileId onlyIfPending:NO];
			break;
		case TGStorageDownloadActionRemove:
			[TGStorageService removeFileFromDownloads:fileId deleteFromCache:NO];
			break;
		default:
			[TGStorageService deleteCachedFile:fileId];
			if (self.didChange)
				self.didChange();
			break;
	}
	[self.source reloadSoon];
}

@end
