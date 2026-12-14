#import "TGStorageDownloadsViewController.h"
#import "TGStorageDownloadsContent.h"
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

static const NSInteger kDownloadNameRequestsPerPass = 24;
static const int32_t kDownloadsPageSize = 24;

enum {
	TGStorageDownloadActionCancel = 1,
	TGStorageDownloadActionDelete,
	TGStorageDownloadActionRemove
};

enum {
	TGStorageDownloadSheetItem = 3401,
	TGStorageDownloadSheetClear
};

@interface TGStorageDownloadsRow : NSObject <TGStorageDownloadsItem>

@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) NSInteger entryIndex;

@end

static const NSTimeInterval kStorageDownloadsRestartDelay = 0.7;

@implementation TGStorageDownloadsRow

@end

@interface TGStorageDownloadsViewController () <TGStorageDownloadsBridge>

@property (nonatomic, strong) NSMutableArray *entries;
@property (nonatomic, strong) TDDownloadedFileCounts *counts;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, strong) NSMutableDictionary *suggestedNames;
@property (nonatomic, assign) BOOL pageLoading;
@property (nonatomic, assign) BOOL pageLoaded;
@property (nonatomic, assign) BOOL pageFailed;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, strong) NSMutableArray *pendingActions;
@property (nonatomic, assign) NSInteger pendingIndex;
@property (nonatomic, strong) id downloadsObserverToken;
@property (nonatomic, strong) id fileStateObserverToken;

@end

@implementation TGStorageDownloadsViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
	_entries = [NSMutableArray array];
	_suggestedNames = [NSMutableDictionary dictionary];
	_pendingIndex = -1;
	return self;
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	if (_downloadsObserverToken)
		[centre removeObserver:_downloadsObserverToken];
	if (_fileStateObserverToken)
		[centre removeObserver:_fileStateObserverToken];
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
		[weakSelf reloadSoon];
	}];
	self.fileStateObserverToken = [TGFileStateDidChange observeOnMainQueue:^(TGFileStateDidChangePayload *payload) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int32_t fileId = (int32_t)payload.fileId;
		if (TGStorageDownloadsListShowsFileId(strongSelf.entries, fileId))
			[strongSelf reloadSoon];
	}];
}

- (TGStorageDownloadsContent *)content {
	NSMutableArray *rows = [NSMutableArray array];
	[self.entries enumerateObjectsUsingBlock:^(TGStorageDownloadEntry *entry, NSUInteger index, BOOL *stop) {
		TGStorageDownloadsRow *row = [[TGStorageDownloadsRow alloc] init];
		row.rowId = [NSString stringWithFormat:@"entry.%lu", (unsigned long)index];
		row.title = [self titleForEntry:entry];
		row.detail = [TGStorageDownloadsText detailForEntry:entry];
		row.entryIndex = (NSInteger)index;
		[rows addObject:row];
	}];
	TGStorageDownloadsRow *clear = [[TGStorageDownloadsRow alloc] init];
	clear.rowId = @"clear";
	clear.title = TGStr_DownloadList_ClearDownloadList();
	clear.entryIndex = -1;
	TGStorageDownloadsContent *content = [[TGStorageDownloadsContent alloc] init];
	content.screenTitle = TGStr_ChatList_Search_FilterDownloads();
	content.pauseAllTitle = [self anyActiveDownloads] ? TGStr_DownloadList_PauseAll() : TGStr_DownloadList_ResumeAll();
	content.canPauseAll = self.entries.count > 0;
	content.hasEntries = self.entries.count > 0;
	content.isLoading = !self.pageLoaded;
	content.loadFailed = self.pageFailed;
	content.showsLoadMore = self.nextOffset.length > 0;
	content.downloadsHeader = [self downloadsHeader];
	content.entryRows = rows;
	content.clearRows = @[ clear ];
	return content;
}

- (BOOL)anyActiveDownloads {
	return self.counts.activeCount > 0;
}

- (NSString *)downloadsHeader {
	BOOL anyActive = self.counts.activeCount > 0 || self.counts.pausedCount > 0;
	return anyActive ? TGStr_DownloadList_DownloadingHeader() : TGStr_DownloadList_DownloadedHeader();
}

- (NSString *)titleForEntry:(TGStorageDownloadEntry *)entry {
	return [TGStorageDownloadsText titleForEntry:entry suggestedNames:self.suggestedNames];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	self.generation++;
	[self.entries removeAllObjects];
	self.nextOffset = nil;
	self.pageLoaded = NO;
	self.pageLoading = NO;
	self.pageFailed = NO;
	[self loadPageFromOffset:@"" completion:completion];
}

- (void)reloadFromStart {
	[self loadWithCompletion:nil];
}

- (void)reloadSoon {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(reloadFromStart) object:nil];
	[self performSelector:@selector(reloadFromStart) withObject:nil afterDelay:kStorageDownloadsRestartDelay];
}

- (void)finishPageWithError:(NSError *)error completion:(void (^)(NSError *error))completion {
	if (completion)
		completion(error);
	else
		[self refreshScreen];
}

- (void)loadPageFromOffset:(NSString *)offset completion:(void (^)(NSError *error))completion {
	if (self.pageLoading)
		return;
	self.pageLoading = YES;
	[self refreshScreen];

	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGStorageService downloadsWithQuery:@""
							  onlyActive:NO
						   onlyCompleted:NO
								  offset:offset
								   limit:kDownloadsPageSize
							  completion:^(TDFoundFileDownloads *found, TDError *error) {
								  TGStorageDownloadsViewController *strongSelf = weakSelf;
								  if (!strongSelf || strongSelf.generation != generation)
									  return;
								  strongSelf.pageLoading = NO;
								  strongSelf.pageLoaded = YES;
								  if (!found || !found.totalCounts) {
									  strongSelf.pageFailed = YES;
									  [strongSelf finishPageWithError:[NSError errorWithDomain:@"TGStorageDownloadsViewController" code:0 userInfo:nil]
														   completion:completion];
									  return;
								  }
								  strongSelf.counts = found.totalCounts;
								  strongSelf.nextOffset = found.nextOffset;
								  for (TDFileDownload *download in found.files)
									  [strongSelf.entries addObject:[TGStorageDownloadEntry entryWithDownload:download]];
								  [strongSelf finishPageWithError:nil completion:completion];
								  [strongSelf fetchMissingNames];
							  }];
}

- (void)fetchMissingNames {
	NSString *directory = [NSSearchPathForDirectoriesInDomains(
		NSDocumentDirectory, NSUserDomainMask, YES) lastObject];
	if (!directory.length)
		return;
	NSInteger asked = 0;
	__weak typeof(self) weakSelf = self;
	for (TGStorageDownloadEntry *entry in self.entries) {
		if (asked >= kDownloadNameRequestsPerPass)
			break;
		if (entry.name.length)
			continue;
		NSNumber *key = @(entry.fileId);
		if ([self.suggestedNames objectForKey:key])
			continue;
		[self.suggestedNames setObject:@"" forKey:key];
		asked++;
		[TGStorageService suggestedFileNameForFile:entry.fileId
									   inDirectory:directory
										completion:^(NSString *suggested) {
											TGStorageDownloadsViewController *strongSelf = weakSelf;
											if (!strongSelf || !suggested.length)
												return;
											[strongSelf.suggestedNames setObject:[suggested lastPathComponent] forKey:key];
											[strongSelf refreshScreen];
										}];
	}
}

- (void)loadMoreDownloads {
	if (!self.pageLoading && self.nextOffset.length)
		[self loadPageFromOffset:self.nextOffset completion:nil];
}

- (void)retryPressed {
	[self reloadFromStart];
}

- (void)pauseAllTapped {
	BOOL pause = [self anyActiveDownloads];
	[TGStorageService setAllDownloadsPaused:pause];
	[self reloadSoon];
}

- (void)selectItem:(id<TGStorageDownloadsItem>)item {
	TGStorageDownloadsRow *row = (TGStorageDownloadsRow *)item;
	if (row.entryIndex < 0) {
		[self presentClearSheet];
		return;
	}
	[self presentSheetForIndex:row.entryIndex];
}

- (void)presentSheetForIndex:(NSInteger)index {
	TGStorageDownloadEntry *entry = [self.entries objectAtIndex:(NSUInteger)index];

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
				sheetWithTitle:[self titleForEntry:entry]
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
		[self reloadSoon];
		if (self.didChange)
			self.didChange();
		return;
	}

	if (actionSheet.tag != TGStorageDownloadSheetItem)
		return;
	NSArray *entries = self.entries;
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
		case TGStorageDownloadActionDelete:
			[TGStorageService deleteCachedFile:fileId];
			if (self.didChange)
				self.didChange();
			break;
	}
	[self reloadSoon];
}

@end
