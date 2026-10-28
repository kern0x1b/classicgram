#import "TGStorageDataSource.h"
#import "TGActionSheet.h"
#import "TGTableScreenController.h"
#import "TGTableRow.h"
#import "TGStorageChatViewController.h"
#import "TGStorageDownloadsViewController.h"
#import "TDDownloadedFileCounts.h"
#import "TGStorageKindName.h"
#import "TGStorageService.h"
#import "TGStorageChatTitle.h"
#import "TGStorageUsage.h"
#import "TDStorageStatistics.h"
#import "TDStorageStatisticsByChat.h"
#import "TDStorageStatisticsFast.h"
#import "TGDiskCache.h"
#import "TGRemoteImageView.h"
#import "TGStrings.h"
#import "TGDevice.h"
#import "TGByteFormat.h"

typedef enum {
	TGStorageActionKinds = 0,
	TGStorageActionEverything,
	TGStorageActionClearDrafts
} TGStorageAction;

enum {
	TGStorageSheetConfirm = 3301,
	TGStorageSheetTTL,
	TGStorageSheetSize
};

static NSString *const TGStorageLocalThumbnailKind = @"tgLocalThumbnails";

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

@interface TGStorageDataSource ()

@property (nonatomic, assign) BOOL working;
@property (nonatomic, assign) BOOL clearingDrafts;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL refreshing;
@property (nonatomic, assign) BOOL detailLoading;
@property (nonatomic, assign) BOOL detailLoaded;
@property (nonatomic, strong) TDStorageStatisticsFast *storage;
@property (nonatomic, strong) NSArray *typeEntries;
@property (nonatomic, assign) long long localThumbnailBytes;
@property (nonatomic, strong) NSArray *chatEntries;
@property (nonatomic, strong) NSArray *pendingKinds;
@property (nonatomic, assign) TGStorageAction pendingAction;
@property (nonatomic, copy) NSString *pendingTitle;
@property (nonatomic, strong) TDDownloadedFileCounts *downloadCounts;
@property (nonatomic, assign) BOOL downloadsFailed;
@property (nonatomic, assign) BOOL statisticsFailed;
@property (nonatomic, assign) BOOL detailFailed;
@property (nonatomic, assign) BOOL unavailableTitleLogged;

@end

@implementation TGStorageDataSource

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
}

- (void)reload {
	[self refresh];
	[self refreshDetail];
}

- (void)appear {
	if (self.loaded && !self.working)
		[self refresh];
}

- (void)refreshScreenIfAttached {
	[self.controller refreshScreen];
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

	[self performSelector:@selector(statsTimedOut) withObject:nil afterDelay:20.0];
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
		[TGStorageService titlesForChatIds:chatIds completion:^(NSDictionary *titles) {
			typeof(self) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf.chatEntries = [innerSelf chatEntriesFrom:chats titles:titles];
			innerSelf.detailLoading = NO;
			innerSelf.detailLoaded = YES;
			innerSelf.detailFailed = NO;
			[innerSelf refreshScreenIfAttached];
		}];
	}];

	[self performSelector:@selector(detailTimedOut) withObject:nil afterDelay:90.0];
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
	for (NSString *kind in sizes) {
		NSDictionary *entry = [sizes objectForKey:kind];
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		long long size = [[entry objectForKey:@"size"] longLongValue];
		if (size <= 0)
			continue;
		[rows addObject:@{@"kind" : kind,
			@"title" : TGStorageKindName(kind),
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

- (BOOL)canClear {
	return self.storage != nil && !self.working && ![self cacheIsEmpty];
}

- (long long)storageTotalBytes {
	return self.storage.filesSize + self.storage.databaseSize + self.storage.languagePackDatabaseSize + self.storage.logSize;
}

- (long long)telegramBytesOnDisk {
	return [self storageTotalBytes] + self.localThumbnailBytes;
}

- (NSInteger)policyTTLSeconds {
	NSDictionary *policy = [TGStorageService cachePolicy];
	id value = [policy objectForKey:@"ttlSeconds"];
	return value ? [value integerValue] : -1;
}

- (long long)policyMaxBytes {
	NSDictionary *policy = [TGStorageService cachePolicy];
	id value = [policy objectForKey:@"maxBytes"];
	return value ? [value longLongValue] : -1;
}

- (NSArray *)policyExcludedChatIds {
	NSDictionary *policy = [TGStorageService cachePolicy];
	NSArray *excluded = [policy objectForKey:@"excludedChatIds"];
	return [excluded isKindOfClass:[NSArray class]] ? excluded : nil;
}

- (BOOL)beginWork {
	if (self.working)
		return NO;
	self.working = YES;
	[self refreshScreenIfAttached];
	[self performSelector:@selector(clearTimedOut) withObject:nil afterDelay:60.0];
	return YES;
}

- (void)clearTimedOut {
	if (!self.working)
		return;
	self.working = NO;
	[self refreshScreenIfAttached];
}

- (void)finishWorkWithFreed:(long long)freed {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(clearTimedOut)
											   object:nil];
	self.working = NO;
	[self refresh];
	[self refreshDetail];
	[self refreshScreenIfAttached];

	NSString *message = freed > 0
		? TGStr_ClearCache_Success(TGMediaFormatBytes(freed), [TGDevice modelName] ?: @"device")
		: TGStr_Storage_NothingToClear();
	UIAlertView *alert = [[UIAlertView alloc]
			initWithTitle:TGStr_Cache_Title()
				  message:message
				 delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[alert show];
}

- (void)applyPolicy {
	if (![self beginWork])
		return;

	__weak typeof(self) weakSelf = self;
	[TGStorageService applyCachePolicyMaxBytes:[self policyMaxBytes]
									ttlSeconds:[self policyTTLSeconds]
							   excludedChatIds:[self policyExcludedChatIds]
									completion:^(long long freed) {
										typeof(self) strongSelf = weakSelf;
										if (!strongSelf || !strongSelf.working)
											return;
										[strongSelf finishWorkWithFreed:freed];
									}];
}

- (void)clearKinds:(NSArray *)kinds {
	if (!kinds || ![self beginWork])
		return;

	BOOL wantsLocal = [kinds containsObject:TGStorageLocalThumbnailKind];
	NSMutableArray *remote = [NSMutableArray arrayWithArray:kinds];
	[remote removeObject:TGStorageLocalThumbnailKind];

	__weak typeof(self) weakSelf = self;
	void (^clearRemote)(long long) = ^(long long localFreed) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.working)
			return;
		if (!remote.count) {
			[strongSelf finishWorkWithFreed:localFreed];
			return;
		}
		[TGStorageService clearCacheCategories:remote completion:^(long long freed) {
			typeof(self) innerSelf = weakSelf;
			if (!innerSelf || !innerSelf.working)
				return;
			[innerSelf finishWorkWithFreed:freed + localFreed];
		}];
	};

	if (wantsLocal) {
		[self purgeLocalThumbnailsWithCompletion:clearRemote];
		return;
	}
	clearRemote(0);
}

- (void)clearEverything {
	if (![self beginWork])
		return;

	__weak typeof(self) weakSelf = self;
	[self purgeLocalThumbnailsWithCompletion:^(long long localFreed) {
		[TGStorageService clearAllCacheWithCompletion:^(long long freed) {
			typeof(self) strongSelf = weakSelf;
			if (!strongSelf || !strongSelf.working)
				return;
			[strongSelf finishWorkWithFreed:freed + localFreed];
		}];
	}];
}

- (void)clearAllDrafts {
	if (self.clearingDrafts)
		return;
	self.clearingDrafts = YES;
	[self refreshScreenIfAttached];

	__weak typeof(self) weakSelf = self;
	[TGStorageService clearAllDraftMessagesExcludingSecretChats:NO completion:^(BOOL ok) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.clearingDrafts = NO;
		[strongSelf refreshScreenIfAttached];

		UIAlertView *alert = [[UIAlertView alloc]
				initWithTitle:TGStr_Cache_Title()
					  message:ok
						  ? TGStr_Privacy_DeleteDrafts_DraftsDeleted()
						  : TGStr_Toast_CouldNotClearDrafts()
					 delegate:nil
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:nil];
		[alert show];
	}];
}

- (void)presentConfirmationWithTitle:(NSString *)title {
	self.pendingTitle = title.length ? title : TGStr_WebSearch_RecentSectionClear();

	UIActionSheet *sheet = [[UIActionSheet alloc]
				 initWithTitle:nil
					  delegate:self
			 cancelButtonTitle:nil
		destructiveButtonTitle:nil
			 otherButtonTitles:nil];
	sheet.tag = TGStorageSheetConfirm;
	[sheet addButtonWithTitle:self.pendingTitle];
	sheet.destructiveButtonIndex = 0;
	[sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.cancelButtonIndex = 1;
	UIViewController *host = self.controller;
	if (host.tabBarController.tabBar)
		[sheet showFromTabBar:host.tabBarController.tabBar];
	else
		[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(host.view.bounds), CGRectGetMidY(host.view.bounds), 1, 1) inView:host.view];
}

- (void)presentPolicySheetForRow:(NSInteger)row {
	NSString *sheetTitle = row == 0 ? TGStr_Cache_KeepMedia()
									: TGStr_Cache_MaximumCacheSize();
	UIActionSheet *sheet = [[UIActionSheet alloc]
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
	UIViewController *host = self.controller;
	if (host.tabBarController.tabBar)
		[sheet showFromTabBar:host.tabBarController.tabBar];
	else
		[sheet tg_showFromRect:[self.controller rectForRowWithIdentifier:row == 0 ? @"keep_media" : @"max_cache"] inView:self.controller.tableView];
}

- (void)confirmClearKinds:(NSArray *)kinds title:(NSString *)title {
	if (![self canClear])
		return;
	self.pendingAction = TGStorageActionKinds;
	self.pendingKinds = kinds ? kinds : @[];
	[self presentConfirmationWithTitle:title];
}

- (void)openChatEntry:(NSDictionary *)entry {
	__weak typeof(self) weakSelf = self;
	TGStorageChatViewController *controller = [[TGStorageChatViewController alloc]
		initWithChatId:(int64_t)[[entry objectForKey:@"chatId"] longLongValue]
			 chatTitle:[entry objectForKey:@"title"]
				 bytes:[[entry objectForKey:@"size"] longLongValue]
			 didChange:^{
				 typeof(self) strongSelf = weakSelf;
				 if (!strongSelf)
					 return;
				 [strongSelf refresh];
				 [strongSelf refreshDetail];
			 }];
	[self.controller.navigationController pushViewController:controller animated:YES];
}

- (void)openDownloads {
	TGStorageDownloadsViewController *controller =
		[[TGStorageDownloadsViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	controller.didChange = ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refresh];
		[strongSelf refreshDetail];
	};
	[self.controller.navigationController pushViewController:controller animated:YES];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (actionSheet.tag == TGStorageSheetTTL || actionSheet.tag == TGStorageSheetSize) {
		if (buttonIndex < 0 || buttonIndex > 3)
			return;
		NSInteger ttl = [self policyTTLSeconds];
		long long maxBytes = [self policyMaxBytes];
		if (actionSheet.tag == TGStorageSheetTTL)
			ttl = kStorageTTLValues[buttonIndex];
		else
			maxBytes = TGStorageSizeValueAtIndex(buttonIndex);
		[TGStorageService setCachePolicyMaxBytes:maxBytes
									  ttlSeconds:ttl
								 excludedChatIds:[self policyExcludedChatIds]];
		[self refreshScreenIfAttached];
		if (ttl > 0 || maxBytes > 0)
			[self applyPolicy];
		return;
	}

	if (buttonIndex != actionSheet.destructiveButtonIndex)
		return;
	TGStorageAction action = self.pendingAction;
	NSArray *kinds = self.pendingKinds;
	self.pendingKinds = nil;
	self.pendingTitle = nil;

	if (action == TGStorageActionEverything)
		[self clearEverything];
	else if (action == TGStorageActionClearDrafts)
		[self clearAllDrafts];
	else
		[self clearKinds:kinds];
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

- (TGTableRow *)placeholderRowWithIdentifier:(NSString *)identifier title:(NSString *)title busy:(BOOL)busy {
	TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:title detail:nil copyable:NO];
	[row withTitleTone:TGTableRowToneDisabled];
	[row busyWhen:busy];
	return row;
}

- (TGTableRow *)clearRowWithIdentifier:(NSString *)identifier title:(NSString *)title action:(dispatch_block_t)action {
	TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:title detail:nil copyable:NO];
	[row destructiveTitleWhen:[self canClear]];
	[row enabledWhen:[self canClear]];
	[row busyWhen:self.working];
	[row tappedWith:action];
	return row;
}

#pragma mark - Screen source

- (long long)diskTotal {
	return TGStorageDiskTotalBytes();
}

- (long long)diskFree {
	return TGStorageDiskFreeBytes();
}

- (NSNumber *)diskTelegramBytes {
	if (!self.storage)
		return nil;
	return @([self telegramBytesOnDisk]);
}

- (BOOL)isBusy {
	return self.working || !self.loaded;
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

- (BOOL)hasOverview {
	return self.storage != nil;
}

- (BOOL)showsStatistics {
	return !self.statisticsFailed;
}

- (BOOL)showsRetry {
	return self.statisticsFailed || self.detailFailed || self.downloadsFailed;
}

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

- (NSArray *)typeRows {
	if (self.detailFailed)
		return @[];
	if (!self.detailLoaded)
		return @[ [self placeholderRowWithIdentifier:@"types_indexing" title:TGStr_Cache_Indexing() busy:YES] ];
	if (!self.typeEntries.count)
		return @[ [self placeholderRowWithIdentifier:@"types_empty" title:TGStr_Storage_NoCachedMedia() busy:NO] ];
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (NSDictionary *entry in self.typeEntries) {
		NSString *kind = [entry objectForKey:@"kind"];
		NSString *title = [entry objectForKey:@"title"];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"type_%@", kind]
													   title:title
													  detail:TGMediaFormatBytes([[entry objectForKey:@"size"] longLongValue])
													copyable:NO];
		if ([self canClear]) {
			[row tappedWith:^{
				typeof(self) strongSelf = weakSelf;
				if (strongSelf)
					[strongSelf confirmClearKinds:@[ kind ] title:TGStr_Storage_ClearKind([title lowercaseString])];
			}];
		}
		[rows addObject:row];
	}
	return rows;
}

- (BOOL)showsChatSection {
	return !self.detailLoaded || self.detailFailed || self.chatEntries.count > 0;
}

- (NSArray *)chatRows {
	if (self.detailFailed)
		return @[];
	if (!self.detailLoaded)
		return @[ [self placeholderRowWithIdentifier:@"chats_indexing" title:TGStr_Cache_Indexing() busy:YES] ];
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (NSDictionary *entry in self.chatEntries) {
		long long chatId = [[entry objectForKey:@"chatId"] longLongValue];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"chat_%lld", chatId]
													   title:[entry objectForKey:@"title"]
													  detail:TGMediaFormatBytes([[entry objectForKey:@"size"] longLongValue])
													copyable:NO];
		row.disclosed = YES;
		[row tappedWith:^{
			typeof(self) strongSelf = weakSelf;
			if (strongSelf)
				[strongSelf openChatEntry:entry];
		}];
		[rows addObject:row];
	}
	return rows;
}

- (NSString *)keepMediaText {
	return TGStorageTTLName([self policyTTLSeconds]);
}

- (NSString *)maxCacheText {
	return TGStorageSizeName([self policyMaxBytes]);
}

- (BOOL)policyEnabled {
	return !self.working;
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

- (NSArray *)clearRows {
	__weak typeof(self) weakSelf = self;
	NSString *photosTitle = [self photosKindTitle];
	NSString *videosTitle = [self videosKindTitle];
	NSString *filesTitle = [self otherFilesKindTitle];
	TGTableRow *photos = [self clearRowWithIdentifier:@"clear_photos" title:photosTitle action:^{
		[weakSelf confirmClearKinds:@[ @"fileTypePhoto" ] title:photosTitle];
	}];
	TGTableRow *videos = [self clearRowWithIdentifier:@"clear_videos" title:videosTitle action:^{
		[weakSelf confirmClearKinds:@[ @"fileTypeVideo", @"fileTypeVideoNote", @"fileTypeAnimation" ] title:videosTitle];
	}];
	TGTableRow *files = [self clearRowWithIdentifier:@"clear_files" title:filesTitle action:^{
		[weakSelf confirmClearKinds:@[ @"fileTypeDocument", @"fileTypeAudio", @"fileTypeVoiceNote" ] title:filesTitle];
	}];
	TGTableRow *drafts = [TGTableRow valueRowWithIdentifier:@"clear_drafts" title:TGStr_Privacy_DeleteDrafts() detail:nil copyable:NO];
	[drafts destructiveTitleWhen:YES];
	[drafts busyWhen:self.clearingDrafts];
	[drafts tappedWith:^{
		[weakSelf deleteDraftsPressed];
	}];
	return @[ photos, videos, files, drafts ];
}

- (void)deleteDraftsPressed {
	if (self.clearingDrafts)
		return;
	self.pendingAction = TGStorageActionClearDrafts;
	self.pendingKinds = nil;
	[self presentConfirmationWithTitle:TGStr_Privacy_DeleteDrafts()];
}

- (void)clearEverythingPressed {
	if (![self canClear])
		return;
	self.pendingAction = TGStorageActionEverything;
	self.pendingKinds = nil;
	[self presentConfirmationWithTitle:TGStr_StorageManagement_ClearAll()];
}

@end
