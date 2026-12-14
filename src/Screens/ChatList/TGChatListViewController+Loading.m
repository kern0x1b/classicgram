#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TDError.h"
#import "TGStringTruncation.h"
#import "TGDateUtils.h"
#import "TGChatDateKind.h"
#import "TGClient+ChatManagement.h"
#import "TGChatListViewControllerInternal.h"
#import "TGAvatarArrivalCoalescer.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGChatFolderLinkPreviewViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGChatViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGFlattenChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGChatService.h"
#import "TGFriendlyError.h"
#import "TGClient+Files.h"
#import "TGClient+SecretChats.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatDerivation.h"
#import "TGFolderListViewController.h"
#import "TGStoryComposer.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGContactsViewController.h"
#import "TGPopupMenu.h"
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGSavedMessagesViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import <QuartzCore/QuartzCore.h>

#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGStoriesViewController.h"
#import "TGImageRender.h"
#import "TGContactsService.h"
const NSTimeInterval kChatListDeferredActionDelay = 1.0;

@implementation TGChatListViewController (Loading)

- (void)reload {
	[self.secretStatusesRequested minusSet:self.secretStatusesFailed];
	[self.secretStatusesFailed removeAllObjects];
	static BOOL firstScreenBuilt = NO;
	static const NSInteger kFirstScreenExtraRows = 4;
	if (self.interactiveMoveInProgress) {
		self.reloadPendingAfterInteractiveMove = YES;
		return;
	}
	self.openSwipeCell = nil;
	[self reportFirstRows];
	[self refreshUnconfirmedSession];
	if (self.showsArchive) {
		self.chats = [TGSettingsService archivedChats];
		[self refreshScreen];
		[self pinHeaderIfSearchBarClipped];
		[self applyInitialScrollOffset];
		[self fetchMissingAvatars];
		[self refreshUnreadCounters];
		return;
	}

	if (self.folderId != 0) {
		__weak typeof(self) weakSelf = self;
		NSInteger requested = self.folderId;
		[TGChatService chatsInList:(TGChatListId)self.folderId limit:self.folderLimit
							completion:^(NSArray *reply, TDError *error) {
								TGChatListViewController *strongSelf = weakSelf;
								if (!strongSelf || strongSelf.folderId != requested)
									return;
								strongSelf.loadingMore = NO;
								if (error) {
									strongSelf.loadErrorText = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
									[strongSelf refreshScreen];
									return;
								}
								strongSelf.loadErrorText = nil;
								strongSelf.chats = reply;
								[strongSelf refreshScreen];
								[strongSelf pinHeaderIfSearchBarClipped];
								[strongSelf refreshUnreadCounters];
								[strongSelf rebuildTableHeader];
								[strongSelf fetchMissingAvatars];
								[strongSelf refreshStoryPosters];
								[strongSelf refreshFolderNewChats];
								[strongSelf pumpFolderIfEmpty:requested];
							}];
		return;
	}

	self.chats = [TGSettingsService chats];
	self.loadingMore = NO;
	BOOL firstScreen = !firstScreenBuilt;
	firstScreenBuilt = YES;
	NSInteger rowLimit = (NSInteger)ceil(self.tableView.bounds.size.height / kRowHeight) + kFirstScreenExtraRows;
	BOOL windowed = firstScreen && (NSInteger)self.chats.count > rowLimit;
	if (windowed)
		self.firstScreenRowLimit = rowLimit;
	if (!self.showsArchive) {
		[self loadCachedAvatarsForFirstFrame];
		[self warmAvatarPlaceholders];
	}
	CFAbsoluteTime screenStarted = CFAbsoluteTimeGetCurrent();
	[self refreshScreen];
	if (firstScreen) {
		TGMarkLaunchStage([NSString stringWithFormat:@"first chat screen built: %lu rows in %.1f ms",
			(unsigned long)(windowed ? rowLimit : (NSInteger)self.chats.count),
			(CFAbsoluteTimeGetCurrent() - screenStarted) * 1000.0]);
	}
	if (windowed) {
		__weak typeof(self) weakSelf = self;
		[CATransaction begin];
		[CATransaction setCompletionBlock:^{
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf.firstScreenRowLimit = 0;
			[strongSelf refreshScreen];
		}];
		[CATransaction commit];
	}
	[self pinHeaderIfSearchBarClipped];
	[self refreshUnreadCounters];
	[self rebuildTableHeader];
	[self fetchMissingAvatars];
	[self refreshStoryPosters];
	[self refreshFolderNewChats];
}

- (void)pumpFolderIfEmpty:(NSInteger)folderId {
	if (folderId == 0 || self.chats.count > 0)
		return;
	if ([self.foldersPumped containsObject:@(folderId)])
		return;
	[self.foldersPumped addObject:@(folderId)];
	[TGChatService loadMoreChatsInList:(TGChatListId)folderId limit:self.folderLimit];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kChatListDeferredActionDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatListViewController *strongSelf = weakSelf;
			if (strongSelf && strongSelf.folderId == folderId)
				[strongSelf reload];
		});
}

- (void)loadMoreIfNeeded {
	if (self.searchResults || self.loadingMore)
		return;
	UITableView *table = self.tableView;
	CGFloat bottom = table.contentOffset.y + table.bounds.size.height;
	if (table.contentSize.height <= 0 || bottom < table.contentSize.height - kRowHeight * 2)
		return;

	[self requestMoreChats];
}

- (BOOL)hasLoadError {
	return self.loadErrorText != nil && self.chats.count > 0;
}

- (void)retryLoadMore {
	self.loadErrorText = nil;
	[self requestMoreChats];
}

- (void)requestMoreChats {
	self.loadingMore = YES;
	if (self.folderId != 0) {
		if ((NSInteger)self.chats.count < self.folderLimit) {
			self.loadingMore = NO;
			return;
		}
		self.folderLimit += 60;
		[TGChatService loadMoreChatsInList:(TGChatListId)self.folderId limit:60 completion:[self moreChatsCompletion]];
		[self reload];
		return;
	}
	[TGChatService loadMoreChatsInList:[self currentListId] limit:60 completion:[self moreChatsCompletion]];
}

- (void (^)(TDError *))moreChatsCompletion {
	__weak typeof(self) weakSelf = self;
	return ^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loadingMore = NO;
		strongSelf.loadErrorText = error ? TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) : nil;
		[strongSelf reload];
	};
}

- (void)reportFirstRows {
	static NSUInteger lastCount = 0;
	static NSTimeInterval firstSeen = 0;
	if (self.showsArchive)
		return;
	NSInteger count = [TGSettingsService chats].count;
	if (!count || count == lastCount)
		return;
	if (firstSeen <= 0)
		firstSeen = [NSDate timeIntervalSinceReferenceDate];
	if ([NSDate timeIntervalSinceReferenceDate] - firstSeen > 20.0)
		return;
	lastCount = count;
}

@end
