#import "TGStorageDownloadsScreenBridge.h"
#import "TGStorageDownloadsContent.h"
#import "TGStrings.h"
#import "TGStorageService.h"
#import "TGStorageInternal.h"
#import "TGStorageDownloadsText.h"
#import "TGStorageDownloadEntry.h"
#import "TDLib.h"

static const NSInteger kDownloadNameRequestsPerPass = 24;
static const int32_t kDownloadsPageSize = 24;

@interface TGStorageDownloadsRow : NSObject <TGStorageDownloadsItem>

@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) NSInteger entryIndex;

@end

@implementation TGStorageDownloadsRow

@end

@interface TGStorageDownloadsScreenBridge ()

@property (nonatomic, strong) NSMutableArray *mutableEntries;
@property (nonatomic, strong) TDDownloadedFileCounts *counts;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, strong) NSMutableDictionary *suggestedNames;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) NSInteger generation;

@end

@implementation TGStorageDownloadsScreenBridge

- (instancetype)init {
	self = [super init];
	if (self) {
		_mutableEntries = [NSMutableArray array];
		_suggestedNames = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
}

- (NSArray *)entries {
	return self.mutableEntries;
}

- (TGStorageDownloadEntry *)entryAtIndex:(NSInteger)index {
	return [self.mutableEntries objectAtIndex:(NSUInteger)index];
}

- (NSString *)titleForEntry:(TGStorageDownloadEntry *)entry {
	return [TGStorageDownloadsText titleForEntry:entry suggestedNames:self.suggestedNames];
}

- (BOOL)anyActiveDownloads {
	return self.counts.activeCount > 0;
}

- (NSString *)downloadsHeader {
	BOOL anyActive = self.counts.activeCount > 0 || self.counts.pausedCount > 0;
	return anyActive ? TGStr_DownloadList_DownloadingHeader() : TGStr_DownloadList_DownloadedHeader();
}

- (TGStorageDownloadsContent *)content {
	NSMutableArray *rows = [NSMutableArray array];
	[self.mutableEntries enumerateObjectsUsingBlock:^(TGStorageDownloadEntry *entry, NSUInteger index, BOOL *stop) {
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
	content.canPauseAll = self.mutableEntries.count > 0;
	content.hasEntries = self.mutableEntries.count > 0;
	content.isLoading = !self.loaded;
	content.loadFailed = self.loadFailed;
	content.showsLoadMore = self.nextOffset.length > 0;
	content.downloadsHeader = [self downloadsHeader];
	content.entryRows = rows;
	content.clearRows = @[ clear ];
	return content;
}

- (void)notifyChange {
	if (self.onChange)
		self.onChange();
}

- (void)finishPageWithError:(NSError *)error completion:(void (^)(NSError *error))completion {
	if (completion)
		completion(error);
	else
		[self notifyChange];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	[self startLoadingWithCompletion:completion];
}

- (void)startLoadingWithCompletion:(void (^)(NSError *error))completion {
	self.generation++;
	[self.mutableEntries removeAllObjects];
	self.nextOffset = nil;
	self.loaded = NO;
	self.loading = NO;
	self.loadFailed = NO;
	[self loadPageFromOffset:@"" completion:completion];
}

- (void)reloadFromStart {
	[self startLoadingWithCompletion:nil];
}

- (void)reloadSoon {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(reloadFromStart) object:nil];
	[self performSelector:@selector(reloadFromStart) withObject:nil afterDelay:0.7];
}

- (void)loadPageFromOffset:(NSString *)offset completion:(void (^)(NSError *error))completion {
	if (self.loading)
		return;
	self.loading = YES;
	[self notifyChange];

	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGStorageService downloadsWithQuery:@""
							  onlyActive:NO
						   onlyCompleted:NO
								  offset:offset
								   limit:kDownloadsPageSize
							  completion:^(TDFoundFileDownloads *found, TDError *error) {
								  TGStorageDownloadsScreenBridge *strongSelf = weakSelf;
								  if (!strongSelf || strongSelf.generation != generation)
									  return;
								  strongSelf.loading = NO;
								  strongSelf.loaded = YES;
								  if (!found || !found.totalCounts) {
									  strongSelf.loadFailed = YES;
									  [strongSelf finishPageWithError:[NSError errorWithDomain:@"TGStorageDownloadsScreenBridge" code:0 userInfo:nil]
														   completion:completion];
									  return;
								  }
								  strongSelf.counts = found.totalCounts;
								  strongSelf.nextOffset = found.nextOffset;
								  for (TDFileDownload *download in found.files)
									  [strongSelf.mutableEntries addObject:[TGStorageDownloadEntry entryWithDownload:download]];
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
	for (TGStorageDownloadEntry *entry in self.mutableEntries) {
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
											TGStorageDownloadsScreenBridge *strongSelf = weakSelf;
											if (!strongSelf || !suggested.length)
												return;
											[strongSelf.suggestedNames setObject:[suggested lastPathComponent] forKey:key];
											[strongSelf notifyChange];
										}];
	}
}

- (void)loadMoreDownloads {
	if (!self.loading && self.nextOffset.length)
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
		if (self.onClearTapped)
			self.onClearTapped();
		return;
	}
	if (self.onEntryTapped)
		self.onEntryTapped(row.entryIndex);
}

@end
