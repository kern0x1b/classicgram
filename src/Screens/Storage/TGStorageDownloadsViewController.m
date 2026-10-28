#import "TGStorageDownloadsViewController.h"
#import "TGStorageDownloadsScreen.h"
#import "TGTableRow.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStorageService.h"
#import "TGClient.h"
#import "TGStorageInternal.h"
#import "TGStorageDownloadsText.h"
#import "TGStorageDownloadEntry.h"
#import "TGDownloadsUpdate.h"
#import "TDDownloadedFileCounts.h"
#import "TDFileDownload.h"
#import "TDFoundFileDownloads.h"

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

@interface TGStorageDownloadsViewController () <TGStorageDownloadsScreenSource>
@property (nonatomic, strong) NSMutableArray *entries;
@property (nonatomic, strong) TDDownloadedFileCounts *counts;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, strong) NSMutableDictionary *suggestedNames;
@property (nonatomic, strong) NSMutableArray *pendingActions;
@property (nonatomic, assign) NSInteger pendingIndex;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, strong) id downloadsObserverToken;
@property (nonatomic, strong) id fileStateObserverToken;
@end

@implementation TGStorageDownloadsViewController

- (instancetype)init {
	__block __weak TGStorageDownloadsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGStorageDownloadsScreenBuild(source); } style:TGStorageDownloadsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_entries = [NSMutableArray array];
	_suggestedNames = [NSMutableDictionary dictionary];
	_pendingIndex = -1;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
	[self installDownloadObservers];
}

- (void)installDownloadObservers {
	if (self.downloadsObserverToken)
		return;
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	NSOperationQueue *main = [NSOperationQueue mainQueue];
	__weak typeof(self) weakSelf = self;
	self.downloadsObserverToken = [centre addObserverForName:TGDownloadsDidChangeNotification
													  object:nil
													   queue:main
												  usingBlock:^(NSNotification *note) {
		(void)note;
		[weakSelf reloadSoon];
	}];
	self.fileStateObserverToken = [centre addObserverForName:TGFileStateDidChangeNotification
													  object:nil
													   queue:main
												  usingBlock:^(NSNotification *note) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int32_t fileId = (int32_t)[note.userInfo[TGFileStateFileIdKey] longLongValue];
		if (TGStorageDownloadsListShowsFileId(strongSelf.entries, fileId))
			[strongSelf reloadSoon];
	}];
}

- (BOOL)anyActiveDownloads {
	return self.counts.activeCount > 0;
}

- (NSString *)screenTitle {
	return TGStr_ChatList_Search_FilterDownloads();
}

- (NSString *)pauseAllTitle {
	return [self anyActiveDownloads] ? TGStr_DownloadList_PauseAll() : TGStr_DownloadList_ResumeAll();
}

- (BOOL)canPauseAll {
	return self.entries.count > 0;
}

- (BOOL)hasEntries {
	return self.entries.count > 0;
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (NSString *)downloadsHeader {
	BOOL anyActive = self.counts.activeCount > 0 || self.counts.pausedCount > 0;
	return anyActive ? TGStr_DownloadList_DownloadingHeader() : TGStr_DownloadList_DownloadedHeader();
}

- (void)pauseAllTapped {
	BOOL pause = [self anyActiveDownloads];
	[TGStorageService setAllDownloadsPaused:pause];
	[self reloadSoon];
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	if (_downloadsObserverToken)
		[centre removeObserver:_downloadsObserverToken];
	if (_fileStateObserverToken)
		[centre removeObserver:_fileStateObserverToken];
}

- (void)reload {
	self.generation++;
	[self.entries removeAllObjects];
	self.nextOffset = nil;
	self.loaded = NO;
	self.loading = NO;
	self.loadFailed = NO;
	[self loadPageFromOffset:@""];
}

- (void)reloadSoon {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(reload)
											   object:nil];
	[self performSelector:@selector(reload) withObject:nil afterDelay:0.7];
}

- (void)retryPressed {
	[self reload];
}

- (void)loadPageFromOffset:(NSString *)offset {
	if (self.loading)
		return;
	self.loading = YES;
	[self refreshScreen];

	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGStorageService downloadsWithQuery:@""
							  onlyActive:NO
						   onlyCompleted:NO
								  offset:offset
								   limit:kDownloadsPageSize
							  completion:^(TDFoundFileDownloads *found, TDError *error) {
								  typeof(self) strongSelf = weakSelf;
								  if (!strongSelf || strongSelf.generation != generation)
									  return;
								  strongSelf.loading = NO;
								  strongSelf.loaded = YES;
								  if (!found || !found.totalCounts) {
									  strongSelf.loadFailed = YES;
									  [strongSelf refreshScreen];
									  return;
								  }
								  strongSelf.counts = found.totalCounts;
								  strongSelf.nextOffset = found.nextOffset;
								  for (TDFileDownload *download in found.files)
									  [strongSelf.entries addObject:[TGStorageDownloadEntry entryWithDownload:download]];
								  [strongSelf refreshScreen];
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
											typeof(self) strongSelf = weakSelf;
											if (!strongSelf || !suggested.length)
												return;
											[strongSelf.suggestedNames setObject:[suggested lastPathComponent] forKey:key];
											[strongSelf refreshScreen];
										}];
	}
}

- (BOOL)showsLoadMore {
	return self.nextOffset.length > 0;
}

- (void)loadMoreDownloads {
	if (!self.loading && self.nextOffset.length)
		[self loadPageFromOffset:self.nextOffset];
}

- (NSArray *)entryRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.entries enumerateObjectsUsingBlock:^(TGStorageDownloadEntry *entry, NSUInteger index, BOOL *stop) {
		NSString *title = [TGStorageDownloadsText titleForEntry:entry suggestedNames:self.suggestedNames];
		NSString *detail = [TGStorageDownloadsText detailForEntry:entry];
		NSString *identifier = [NSString stringWithFormat:@"entry.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier
													   title:title
													  detail:detail
													copyable:NO];
		row.titleStyle = TGTableTextStyleBold17;
		row.detailStyle = TGTableTextStyleRegular16;
		row.action = ^{ [weakSelf presentSheetForIndex:(NSInteger)index]; };
		[rows addObject:row];
	}];
	return rows;
}

- (NSArray *)clearRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow destructiveRowWithIdentifier:@"clear"
												 title:TGStr_DownloadList_ClearDownloadList()
											   enabled:YES
												action:^{ [weakSelf presentClearSheet]; }] ];
}

- (void)presentSheetForIndex:(NSInteger)index {
	TGStorageDownloadEntry *entry = [self.entries objectAtIndex:index];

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
				sheetWithTitle:[TGStorageDownloadsText titleForEntry:entry
																suggestedNames:self.suggestedNames]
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
	if (self.pendingIndex < 0 || self.pendingIndex >= (NSInteger)self.entries.count)
		return;
	if (buttonIndex < 0 || buttonIndex >= (NSInteger)self.pendingActions.count)
		return;

	NSInteger index = self.pendingIndex;
	TGStorageDownloadEntry *entry = [self.entries objectAtIndex:index];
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
	[self reloadSoon];
}

@end
