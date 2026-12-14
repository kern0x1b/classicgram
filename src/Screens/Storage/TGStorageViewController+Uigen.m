#import "TGStorageInternal.h"
#import "TGStorageFields.h"
#import "TGStorageChatViewController.h"
#import "TGStorageDownloadsViewController.h"
#import "TGStorageClearing.h"
#import "TGStorageService.h"
#import "TGStorageCachePolicy.h"
#import "TGStorageChatTitle.h"
#import "TGStorageUsage.h"
#import "TGDiskCache.h"
#import "TGRemoteImageView.h"
#import "TGStrings.h"
#import "TGByteFormat.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TDLib.h"
#import "TGStorageModels.h"

enum {
	TGStorageSheetConfirm = 3301,
	TGStorageSheetTTL,
	TGStorageSheetSize
};

static const NSInteger kStorageTTLValues[4] = {3 * 24 * 60 * 60,
	7 * 24 * 60 * 60,
	30 * 24 * 60 * 60,
	-1};

static long long TGStorageDiskTotalBytes(void) {
	static long long total = -2;
	if (total == -2) {
		total = 0;
		NSDictionary *attributes = [[NSFileManager defaultManager]
			attributesOfFileSystemForPath:NSHomeDirectory()
									error:NULL];
		id value = [attributes objectForKey:NSFileSystemSize];
		if ([value respondsToSelector:@selector(longLongValue)])
			total = [value longLongValue];
	}
	return total;
}

static long long TGStorageDiskFreeBytes(void) {
	NSDictionary *attributes = [[NSFileManager defaultManager]
		attributesOfFileSystemForPath:NSHomeDirectory()
								error:NULL];
	id value = [attributes objectForKey:NSFileSystemFreeSize];
	if ([value respondsToSelector:@selector(longLongValue)])
		return [value longLongValue];
	return 0;
}

static const long long kStorageSizeLadder[8] = {256LL * 1024 * 1024,
	512LL * 1024 * 1024,
	1LL * 1024 * 1024 * 1024,
	2LL * 1024 * 1024 * 1024,
	5LL * 1024 * 1024 * 1024,
	8LL * 1024 * 1024 * 1024,
	16LL * 1024 * 1024 * 1024,
	32LL * 1024 * 1024 * 1024};

static long long TGStorageSizeValueAtIndex(NSInteger index) {
	static long long choices[4] = {0, 0, 0, -1};
	if (choices[0] == 0) {
		long long total = TGStorageDiskTotalBytes();
		long long ceiling = total > 0 ? total / 4 : 0;
		NSInteger picked = 0;
		long long found[3] = {0, 0, 0};
		for (NSInteger i = 7; i >= 0 && picked < 3; i--) {
			if (ceiling > 0 && kStorageSizeLadder[i] > ceiling)
				continue;
			found[picked++] = kStorageSizeLadder[i];
		}
		if (picked < 3) {
			for (NSInteger i = 0; i < 3; i++)
				found[i] = kStorageSizeLadder[2 - i];
		}
		choices[0] = found[2];
		choices[1] = found[1];
		choices[2] = found[0];
	}
	if (index < 0 || index > 3)
		return -1;
	return choices[index];
}

static NSString *TGStorageTTLName(NSInteger ttl) {
	if (ttl <= 0)
		return TGStr_MessageTimer_Forever();
	if (ttl <= 3 * 24 * 60 * 60)
		return TGStr_MessageTimer_Days(3);
	if (ttl <= 7 * 24 * 60 * 60)
		return TGStr_MessageTimer_Weeks(1);
	if (ttl <= 30 * 24 * 60 * 60)
		return TGStr_MessageTimer_Months(1);
	return TGStr_MessageTimer_Days((NSInteger)(ttl / (24 * 60 * 60)));
}

static NSString *TGStorageSizeName(long long maxBytes) {
	if (maxBytes <= 0)
		return TGStr_Cache_NoLimit();
	return TGMediaFormatBytes(maxBytes);
}

static const NSTimeInterval kStorageStatsTimeout = 20.0;
static const NSTimeInterval kStorageDetailTimeout = 90.0;
static const NSTimeInterval kStorageClearTimeout = 60.0;

@implementation TGStorageViewController (Uigen)

#pragma mark - models

- (NSArray *)typeModels {
	if (self.detailFailed)
		return @[];
	if (!self.detailLoaded)
		return @[@{@"identifier" : @"types.indexing", @"title" : TGStr_Cache_Indexing(), @"isIndexing" : @YES}];
	if (!self.typeEntries.count)
		return @[@{@"identifier" : @"types.empty", @"title" : TGStr_Storage_NoCachedMedia(), @"isEmpty" : @YES}];
	NSMutableArray *models = [NSMutableArray array];
	for (NSDictionary *entry in self.typeEntries) {
		NSNumber *kind = [entry objectForKey:@"kind"];
		TDFileType *fileType = TGStorageFileTypeObject(kind.integerValue);
		NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:@{
			@"identifier" : [NSString stringWithFormat:@"type.%@", kind],
			@"title" : [entry objectForKey:@"title"],
			@"detail" : TGMediaFormatBytes([[entry objectForKey:@"size"] longLongValue]),
			@"kind" : kind ?: @(0)}];
		model[[self canClear] && fileType ? @"isEntry" : @"isPlain"] = @YES;
		[models addObject:model];
	}
	return models;
}

- (NSArray *)chatModels {
	if (self.detailFailed)
		return @[];
	if (!self.detailLoaded)
		return @[@{@"identifier" : @"chats.indexing", @"title" : TGStr_Cache_Indexing(), @"isIndexing" : @YES}];
	NSMutableArray *models = [NSMutableArray array];
	for (NSDictionary *entry in self.chatEntries) {
		long long chatId = [[entry objectForKey:@"chatId"] longLongValue];
		[models addObject:@{@"identifier" : [NSString stringWithFormat:@"chat.%lld", chatId],
			@"chatId" : @(chatId),
			@"title" : [entry objectForKey:@"title"],
			@"size" : [entry objectForKey:@"size"],
			@"detail" : TGMediaFormatBytes([[entry objectForKey:@"size"] longLongValue]),
			@"isDisclosure" : @YES}];
	}
	return models;
}

- (NSDictionary *)clearModelWithIdentifier:(NSString *)identifier title:(NSString *)title kind:(NSString *)kind {
	NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:@{
		@"identifier" : identifier,
		@"title" : title,
		@"kind" : kind}];
	model[[self canClear] ? @"isFileActive" : @"isFileInactive"] = @YES;
	return model;
}

- (NSArray *)clearModels {
	return @[
		[self clearModelWithIdentifier:@"clear.photos" title:[self photosKindTitle] kind:@"photos"],
		[self clearModelWithIdentifier:@"clear.videos" title:[self videosKindTitle] kind:@"videos"],
		[self clearModelWithIdentifier:@"clear.files" title:[self otherFilesKindTitle] kind:@"files"],
		@{@"identifier" : @"clear.drafts", @"title" : TGStr_Privacy_DeleteDrafts(), @"kind" : @"drafts", @"isDrafts" : @YES}];
}

- (void)applyModels {
	self.list.typeRowsModels = [self typeModels];
	self.list.chatRowsModels = [self chatModels];
	self.list.clearRowsModels = [self clearModels];
}

- (TGStorageModels *)modelsContainer {
	TGStorageModels *container = [[TGStorageModels alloc] init];
	container.typeRows = [self typeModels];
	container.chatRows = [self chatModels];
	container.clearRows = [self clearModels];
	return container;
}

- (void)refreshScreenIfAttached {
	[self applyModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGStorageModels *container, NSError *error))completion {
	[self refresh];
	[self refreshDetail];
	if (completion) {
		TGStorageModels *container = [self modelsContainer];
		completion(container, nil);
	}
}

#pragma mark - screen getters

- (long long)diskTotal {
	return TGStorageDiskTotalBytes();
}

- (long long)diskFree {
	return TGStorageDiskFreeBytes();
}

- (id)diskTelegramBytes {
	return self.storage ? @([self telegramBytesOnDisk]) : nil;
}

- (BOOL)showsRetry {
	return self.statisticsFailed || self.detailFailed || self.downloadsFailed;
}

- (BOOL)isBusy {
	return self.working || !self.loaded;
}

- (BOOL)isWorking {
	return self.working;
}

- (BOOL)clearingDrafts {
	return self.clearingDraftsFlag;
}

- (NSString *)sizeText {
	if (!self.storage)
		return @"";
	return [self cacheIsEmpty] ? TGStr_Cache_ClearEmpty() : TGMediaFormatBytes(self.storage.filesSize);
}

- (NSString *)filesText {
	if (!self.storage)
		return @"";
	return [NSString stringWithFormat:@"%ld", (long)self.storage.fileCount];
}

- (NSString *)totalText {
	if (!self.storage)
		return @"";
	return TGMediaFormatBytes([self storageTotalBytes]);
}

- (NSString *)freeText {
	long long freeBytes = TGStorageDiskFreeBytes();
	long long total = TGStorageDiskTotalBytes();
	if (freeBytes > 0 && total > 0)
		return TGStr_Storage_SizeProgress(TGMediaFormatBytes(freeBytes), TGMediaFormatBytes(total));
	if (freeBytes > 0)
		return TGMediaFormatBytes(freeBytes);
	return @"";
}

- (BOOL)hasOverview {
	return self.storage != nil;
}

- (BOOL)showsStatistics {
	return !self.statisticsFailed;
}

- (BOOL)showsChatSection {
	return !self.detailLoaded || self.detailFailed || self.chatEntries.count > 0;
}

- (NSString *)keepMediaText {
	return TGStorageTTLName([TGStorageService cachePolicy].ttlSeconds);
}

- (NSString *)maxCacheText {
	return TGStorageSizeName([TGStorageService cachePolicy].maxBytes);
}

- (BOOL)policyEnabled {
	return !self.working;
}

- (NSString *)downloadsDetailText {
	if (self.downloadsFailed)
		return TGStr_Settings_ValueUnavailable();
	if (!self.downloadCounts)
		return @"";
	NSInteger active = self.downloadCounts.activeCount;
	NSInteger paused = self.downloadCounts.pausedCount;
	NSInteger completed = self.downloadCounts.completedCount;
	if (active + paused + completed == 0)
		return TGStr_Storage_DownloadsNone();
	NSString *done = TGStr_Storage_DownloadsCompletedCount(completed);
	if (active + paused == 0)
		return done;
	NSString *inProgress = TGStr_Storage_DownloadsInProgressCount(active + paused);
	return [NSString stringWithFormat:@"%@, %@", inProgress, done];
}

- (BOOL)canClear {
	return self.storage != nil && !self.working && ![self cacheIsEmpty];
}

#pragma mark - selection

- (void)selectTypeRowsModel:(NSDictionary *)model {
	TDFileType *fileType = TGStorageFileTypeObject([model[@"kind"] integerValue]);
	if (fileType)
		[self confirmClearFileTypes:@[ fileType ] title:TGStr_Storage_ClearKind([model[@"title"] lowercaseString]) anchor:[self rectForRowWithIdentifier:[@"types_" stringByAppendingString:model[@"identifier"]]]];
}

- (void)selectChatRowsModel:(NSDictionary *)model {
	__weak typeof(self) weakSelf = self;
	TGStorageChatViewController *controller = [[TGStorageChatViewController alloc]
		initWithChatId:(int64_t)[model[@"chatId"] longLongValue]
			 chatTitle:model[@"title"]
				 bytes:[model[@"size"] longLongValue]
			 didChange:^{
				 typeof(self) strongSelf = weakSelf;
				 if (!strongSelf)
					 return;
				 [strongSelf refresh];
				 [strongSelf refreshDetail];
			 }];
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)selectClearRowsModel:(NSDictionary *)model {
	NSString *kind = model[@"kind"];
	NSString *title = model[@"title"];
	CGRect anchor = [self rectForRowWithIdentifier:[@"clear_" stringByAppendingString:model[@"identifier"]]];
	if ([kind isEqualToString:@"drafts"]) {
		[self deleteDraftsPressedWithAnchor:anchor];
	} else if ([kind isEqualToString:@"photos"]) {
		[self confirmClearFileTypes:@[ TGStorageFileTypeObject(TDFileTypeKindFileTypePhoto) ] title:title anchor:anchor];
	} else if ([kind isEqualToString:@"videos"]) {
		[self confirmClearFileTypes:@[ TGStorageFileTypeObject(TDFileTypeKindFileTypeVideo), TGStorageFileTypeObject(TDFileTypeKindFileTypeVideoNote), TGStorageFileTypeObject(TDFileTypeKindFileTypeAnimation) ] title:title anchor:anchor];
	} else if ([kind isEqualToString:@"files"]) {
		[self confirmClearFileTypes:@[ TGStorageFileTypeObject(TDFileTypeKindFileTypeDocument), TGStorageFileTypeObject(TDFileTypeKindFileTypeAudio), TGStorageFileTypeObject(TDFileTypeKindFileTypeVoiceNote) ] title:title anchor:anchor];
	}
}

#pragma mark - actions

- (void)retryPressed {
	self.loaded = NO;
	self.detailLoaded = NO;
	self.statisticsFailed = NO;
	self.detailFailed = NO;
	self.downloadsFailed = NO;
	[self refreshScreenIfAttached];
	[self refresh];
	[self refreshDetail];
}

- (void)keepMediaPressed {
	if (self.working)
		return;
	[self presentPolicySheetForRow:0];
}

- (void)maxCachePressed {
	if (self.working)
		return;
	[self presentPolicySheetForRow:1];
}

- (void)openDownloads {
	TGStorageDownloadsViewController *controller = [[TGStorageDownloadsViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	controller.didChange = ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refresh];
		[strongSelf refreshDetail];
	};
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)clearEverythingPressed {
	if (![self canClear])
		return;
	self.pendingAction = TGStorageActionEverything;
	self.pendingFileTypes = nil;
	[self presentConfirmationWithTitle:TGStr_StorageManagement_ClearAll() anchor:[self rectForRowWithIdentifier:@"everything.clear_all"]];
}

#pragma mark - business

- (void)appear {
	if (self.loaded && !self.working)
		[self refresh];
}

- (void)refresh {
	if (self.refreshing)
		return;
	self.refreshing = YES;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(statsTimedOut)
											   object:nil];

	__weak typeof(self) weakSelf = self;
	[TGStorageService storageStatisticsFastWithCompletion:^(TDStorageStatisticsFast *statistics, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.refreshing)
			return;
		[NSObject cancelPreviousPerformRequestsWithTarget:strongSelf selector:@selector(statsTimedOut) object:nil];
		strongSelf.refreshing = NO;
		strongSelf.loaded = YES;
		strongSelf.storage = statistics;
		strongSelf.statisticsFailed = !statistics;
		[strongSelf refreshScreenIfAttached];
	}];

	[TGStorageService downloadTotalsWithCompletion:^(TDDownloadedFileCounts *counts, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.downloadsFailed = !counts;
		strongSelf.downloadCounts = counts;
		[strongSelf refreshScreenIfAttached];
	}];

	[self performSelector:@selector(statsTimedOut) withObject:nil afterDelay:kStorageStatsTimeout];
}

- (void)statsTimedOut {
	if (!self.refreshing)
		return;
	self.refreshing = NO;
	self.working = NO;
	self.loaded = YES;
	self.storage = nil;
	self.statisticsFailed = YES;
	[self refreshScreenIfAttached];
}

- (void)refreshDetail {
	if (self.detailLoading)
		return;
	self.detailLoading = YES;
	[self refreshScreenIfAttached];

	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
		long long local = (long long)[TGDiskCache imageBytesOnDisk];
		dispatch_async(dispatch_get_main_queue(), ^{
			typeof(self) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf.localThumbnailBytes = local;
			if (strongSelf.detailLoaded)
				[strongSelf refreshScreenIfAttached];
		});
	});
	[TGStorageService storageStatisticsWithChatLimit:24 completion:^(TDStorageStatistics *statistics, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[NSObject cancelPreviousPerformRequestsWithTarget:strongSelf selector:@selector(detailTimedOut) object:nil];
		if (!statistics) {
			[strongSelf finishDetailFailed];
			return;
		}
		NSArray *chats = TGStorageLargestChats(statistics.byChat, 24);
		NSMutableArray *chatIds = [NSMutableArray array];
		for (TDStorageStatisticsByChat *chat in chats) {
			if (chat.chatId != 0)
				[chatIds addObject:@(chat.chatId)];
		}
		strongSelf.typeEntries = [strongSelf sortedTypeEntriesFrom:TGStorageSizesByFileTypeAcrossChats(chats)];
		[TGStorageService titlesForChatIds:chatIds completion:^(NSDictionary *titles, TDError *error) {
			typeof(self) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (error) {
				[innerSelf finishDetailFailed];
				return;
			}
			innerSelf.chatEntries = [innerSelf chatEntriesFrom:chats titles:titles];
			innerSelf.detailLoading = NO;
			innerSelf.detailLoaded = YES;
			innerSelf.detailFailed = NO;
			[innerSelf refreshScreenIfAttached];
		}];
	}];

	[self performSelector:@selector(detailTimedOut) withObject:nil afterDelay:kStorageDetailTimeout];
}

- (void)detailTimedOut {
	if (!self.detailLoading)
		return;
	[self finishDetailFailed];
}

- (void)finishDetailFailed {
	self.detailLoading = NO;
	self.detailLoaded = YES;
	self.detailFailed = YES;
	self.typeEntries = @[];
	self.chatEntries = @[];
	[self refreshScreenIfAttached];
}

- (NSArray *)sortedTypeEntriesFrom:(NSDictionary *)sizes {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSNumber *kind in sizes) {
		NSDictionary *entry = [sizes objectForKey:kind];
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		long long size = [[entry objectForKey:@"size"] longLongValue];
		if (size <= 0)
			continue;
		[rows addObject:@{@"kind" : kind,
			@"title" : TGStorageFileTypeTitle(kind.integerValue),
			@"size" : [NSNumber numberWithLongLong:size],
			@"count" : [entry objectForKey:@"count"] ?: [NSNumber numberWithInt:0]}];
	}
	[rows sortUsingComparator:^NSComparisonResult(id a, id b) {
		long long sa = [[a objectForKey:@"size"] longLongValue];
		long long sb = [[b objectForKey:@"size"] longLongValue];
		if (sa == sb)
			return NSOrderedSame;
		return sa > sb ? NSOrderedAscending : NSOrderedDescending;
	}];
	return rows;
}

- (NSArray *)chatEntriesFrom:(NSArray *)chats titles:(NSDictionary *)titles {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDStorageStatisticsByChat *chat in chats) {
		TGStorageChatTitleState state = TGStorageChatTitleStateFor(chat.chatId, titles);
		if (state == TGStorageChatTitleStateUnavailable && !self.unavailableTitleLogged) {
			self.unavailableTitleLogged = YES;
			NSLog(@"storage: a chat in the storage statistics has no title from the lookup and is shown as unavailable");
		}
		[rows addObject:@{@"chatId" : @(chat.chatId),
			@"title" : TGStorageChatTitleText(state, titles[@(chat.chatId)]),
			@"size" : @(chat.size)}];
	}
	return rows;
}

- (void)purgeLocalThumbnailsWithCompletion:(void (^)(long long freed))completion {
	[TGRemoteImageView tgPurgeMemoryCache];
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
		long long before = (long long)[TGDiskCache imageBytesOnDisk];
		[TGDiskCache clearImages];
		long long after = (long long)[TGDiskCache imageBytesOnDisk];
		dispatch_async(dispatch_get_main_queue(), ^{
			typeof(self) strongSelf = weakSelf;
			if (strongSelf)
				strongSelf.localThumbnailBytes = after;
			if (completion)
				completion(before - after);
		});
	});
}

- (BOOL)cacheIsEmpty {
	return self.storage != nil && self.storage.filesSize <= 0 && self.storage.fileCount <= 0;
}

- (long long)storageTotalBytes {
	return self.storage.filesSize + self.storage.databaseSize + self.storage.languagePackDatabaseSize + self.storage.logSize;
}

- (long long)telegramBytesOnDisk {
	return [self storageTotalBytes] + self.localThumbnailBytes;
}

- (BOOL)beginWork {
	if (self.working)
		return NO;
	self.working = YES;
	[self refreshScreenIfAttached];
	[self performSelector:@selector(clearTimedOut) withObject:nil afterDelay:kStorageClearTimeout];
	return YES;
}

- (void)clearTimedOut {
	if (!self.working)
		return;
	self.working = NO;
	[self refreshScreenIfAttached];
}

- (void)finishWorkWithFreed:(long long)freed error:(TDError *)error {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(clearTimedOut)
											   object:nil];
	self.working = NO;
	[self refresh];
	[self refreshDetail];
	[self refreshScreenIfAttached];

	NSString *message = TGStorageClearResultText(freed, error);
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_Cache_Title()
				  message:message
				 delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[alert show];
}

- (void)applyPolicy {
	TGStorageCachePolicy *policy = [TGStorageService cachePolicy];
	if (![self beginWork])
		return;

	__weak typeof(self) weakSelf = self;
	[TGStorageService applyCachePolicyMaxBytes:policy.maxBytes
									ttlSeconds:policy.ttlSeconds
							   excludedChatIds:policy.excludedChatIds
									completion:^(long long freed, TDError *error) {
										typeof(self) strongSelf = weakSelf;
										if (!strongSelf || !strongSelf.working)
											return;
										[strongSelf finishWorkWithFreed:freed error:error];
									}];
}

- (void)clearFileTypes:(NSArray *)fileTypes {
	if (!fileTypes || ![self beginWork])
		return;

	__weak typeof(self) weakSelf = self;
	[TGStorageService clearCacheCategories:fileTypes completion:^(long long freed, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.working)
			return;
		[strongSelf finishWorkWithFreed:freed error:error];
	}];
}

- (void)clearEverything {
	if (![self beginWork])
		return;

	__weak typeof(self) weakSelf = self;
	[self purgeLocalThumbnailsWithCompletion:^(long long localFreed) {
		[TGStorageService clearAllCacheWithCompletion:^(long long freed, TDError *error) {
			typeof(self) strongSelf = weakSelf;
			if (!strongSelf || !strongSelf.working)
				return;
			[strongSelf finishWorkWithFreed:freed + localFreed error:error];
		}];
	}];
}

- (void)clearAllDrafts {
	if (self.clearingDraftsFlag)
		return;
	self.clearingDraftsFlag = YES;
	[self refreshScreenIfAttached];

	__weak typeof(self) weakSelf = self;
	[TGStorageService clearAllDraftMessagesExcludingSecretChats:NO completion:^(TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.clearingDraftsFlag = NO;
		[strongSelf refreshScreenIfAttached];

		TGAlertView *alert = [[TGAlertView alloc]
				initWithTitle:TGStr_Cache_Title()
					  message:error
						  ? TGStr_Toast_CouldNotClearDrafts()
						  : TGStr_Privacy_DeleteDrafts_DraftsDeleted()
					 delegate:nil
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:nil];
		[alert show];
	}];
}

- (NSString *)photosKindTitle {
	return TGStr_Storage_ClearKind([TGStr_Cache_Photos() lowercaseString]);
}

- (NSString *)videosKindTitle {
	return TGStr_Storage_ClearKind([TGStr_Cache_Videos() lowercaseString]);
}

- (NSString *)otherFilesKindTitle {
	return TGStr_Storage_ClearKind(TGStr_Cache_OtherFiles());
}

- (void)presentConfirmationWithTitle:(NSString *)title anchor:(CGRect)anchor {
	NSString *actionTitle = title.length ? title : TGStr_WebSearch_RecentSectionClear();

	TGActionSheet *sheet = [[TGActionSheet alloc]
				 initWithTitle:nil
					  delegate:self
			 cancelButtonTitle:nil
		destructiveButtonTitle:nil
			 otherButtonTitles:nil];
	sheet.tag = TGStorageSheetConfirm;
	[sheet addButtonWithTitle:actionTitle];
	sheet.destructiveButtonIndex = 0;
	[sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.cancelButtonIndex = 1;
	if (self.tabBarController.tabBar && UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad)
		[sheet showFromTabBar:self.tabBarController.tabBar];
	else
		[sheet tg_showFromRect:anchor inView:self.tableView];
}

- (void)presentPolicySheetForRow:(NSInteger)row {
	NSString *sheetTitle = row == 0 ? TGStr_Cache_KeepMedia()
									: TGStr_Cache_MaximumCacheSize();
	TGActionSheet *sheet = [[TGActionSheet alloc]
				 initWithTitle:sheetTitle
					  delegate:self
			 cancelButtonTitle:nil
		destructiveButtonTitle:nil
			 otherButtonTitles:nil];
	sheet.tag = row == 0 ? TGStorageSheetTTL : TGStorageSheetSize;
	if (row == 0) {
		for (NSInteger i = 0; i < 4; i++)
			[sheet addButtonWithTitle:TGStorageTTLName(kStorageTTLValues[i])];
	} else {
		for (NSInteger i = 0; i < 4; i++)
			[sheet addButtonWithTitle:TGStorageSizeName(TGStorageSizeValueAtIndex(i))];
	}
	sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
	if (self.tabBarController.tabBar && UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad)
		[sheet showFromTabBar:self.tabBarController.tabBar];
	else
		[sheet tg_showFromRect:[self rectForRowWithIdentifier:row == 0 ? @"policy.keep_media" : @"policy.max_cache"] inView:self.tableView];
}

- (void)confirmClearFileTypes:(NSArray *)fileTypes title:(NSString *)title anchor:(CGRect)anchor {
	if (![self canClear])
		return;
	self.pendingAction = TGStorageActionKinds;
	self.pendingFileTypes = fileTypes;
	[self presentConfirmationWithTitle:title anchor:anchor];
}

- (void)deleteDraftsPressedWithAnchor:(CGRect)anchor {
	if (self.clearingDraftsFlag)
		return;
	self.pendingAction = TGStorageActionClearDrafts;
	self.pendingFileTypes = nil;
	[self presentConfirmationWithTitle:TGStr_Privacy_DeleteDrafts() anchor:anchor];
}

#pragma mark - UIActionSheetDelegate

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (actionSheet.tag == TGStorageSheetTTL || actionSheet.tag == TGStorageSheetSize) {
		if (buttonIndex < 0 || buttonIndex > 3)
			return;
		TGStorageCachePolicy *current = [TGStorageService cachePolicy];
		NSInteger ttl = current.ttlSeconds;
		long long maxBytes = current.maxBytes;
		if (actionSheet.tag == TGStorageSheetTTL)
			ttl = kStorageTTLValues[buttonIndex];
		else
			maxBytes = TGStorageSizeValueAtIndex(buttonIndex);
		[TGStorageService setCachePolicy:[TGStorageCachePolicy policyWithMaxBytes:maxBytes
									  ttlSeconds:ttl
								 excludedChatIds:current.excludedChatIds]];
		[self refreshScreenIfAttached];
		if (ttl > 0 || maxBytes > 0)
			[self applyPolicy];
		return;
	}

	if (buttonIndex != actionSheet.destructiveButtonIndex)
		return;
	TGStorageAction action = self.pendingAction;
	NSArray *fileTypes = self.pendingFileTypes;
	self.pendingFileTypes = nil;

	if (action == TGStorageActionEverything)
		[self clearEverything];
	else if (action == TGStorageActionClearDrafts)
		[self clearAllDrafts];
	else
		[self clearFileTypes:fileTypes];
}

@end
