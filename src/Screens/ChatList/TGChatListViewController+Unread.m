#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGUnreadSummaryKey.h"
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
#import "TGSnackbar.h"
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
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
@implementation TGChatListViewController (Unread)

- (void)refreshUnreadCounters {
	TGClient *client = [TGClient shared];
	BOOL includeMuted = [TGPreferences badgeIncludesMuted];
	BOOL countChats = [TGPreferences badgeCountsUnreadChats];
	NSString *messagesKey = TGUnreadSummaryKeyForBadge(countChats, includeMuted);
	if (![self.listUnreadIsNative containsObject:@(TGChatListMain)]) {
		NSDictionary *main = TGReplyDictionary([TGChatService unreadSummaryForList:TGChatListMain]);
		if ([main[messagesKey] isKindOfClass:[NSNumber class]])
			self.listUnread[@(TGChatListMain)] = main[messagesKey];
	}
	if (![self.listUnreadIsNative containsObject:@(TGChatListArchive)]) {
		NSDictionary *archive = TGReplyDictionary([TGChatService unreadSummaryForList:TGChatListArchive]);
		if ([archive[messagesKey] isKindOfClass:[NSNumber class]])
			self.listUnread[@(TGChatListArchive)] = archive[messagesKey];
	}

	static NSTimeInterval lastFolderSweep = 0;
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - lastFolderSweep < 5.0)
		return;
	lastFolderSweep = now;

	__weak typeof(self) weakSelf = self;
	for (id entry in (TGReplyArray(client.folders))) {
		NSDictionary *folder = TGReplyDictionary(entry);
		NSInteger listId = [folder[@"id"] integerValue];
		if (listId == 0)
			continue;
		if ([self.listUnreadIsNative containsObject:@(listId)])
			continue;
		[TGChatService chatsInList:(TGChatListId)listId limit:100 completion:^(NSArray *reply, TDError *error) {
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			if ([strongSelf.listUnreadIsNative containsObject:@(listId)])
				return;
			NSInteger total = [TGChatService unreadBadgeCountForChats:(TGReplyArray(reply))
															  countsChats:countChats
															includesMuted:includeMuted];
			if ([strongSelf.listUnread[@(listId)] integerValue] == total)
				return;
			strongSelf.listUnread[@(listId)] = @(total);
			[strongSelf rebuildTableHeader];
		}];
	}
}

- (void)handleUnreadMessageCountUpdate:(TGUnreadMessageCountDidChangePayload *)payload {
	NSNumber *listIdNumber = @(payload.listId);
	if ([TGPreferences badgeCountsUnreadChats])
		return;
	BOOL includeMuted = [TGPreferences badgeIncludesMuted];
	NSNumber *count = @(includeMuted ? payload.unreadCount : payload.unmutedUnreadCount);
	[self.listUnreadIsNative addObject:listIdNumber];
	if ([self.listUnread[listIdNumber] isEqual:count])
		return;
	self.listUnread[listIdNumber] = count;
	[self rebuildTableHeader];
}

- (void)handleUnreadChatCountUpdate:(TGUnreadChatCountDidChangePayload *)payload {
	NSNumber *listIdNumber = @(payload.listId);
	if (![TGPreferences badgeCountsUnreadChats])
		return;
	BOOL includeMuted = [TGPreferences badgeIncludesMuted];
	NSNumber *count = @(includeMuted ? payload.unreadChats : payload.unmutedUnreadChats);
	[self.listUnreadIsNative addObject:listIdNumber];
	if ([self.listUnread[listIdNumber] isEqual:count])
		return;
	self.listUnread[listIdNumber] = count;
	[self rebuildTableHeader];
}

- (NSString *)unreadSuffixForList:(TGChatListId)list {
	NSInteger count = [self.listUnread[@(list)] integerValue];
	if (count <= 0)
		return @"";
	return [NSString stringWithFormat:@"  (%ld)", (long)count];
}

- (void)markCurrentListAsRead {
	__weak typeof(self) weakSelf = self;
	[TGChatService markListAsRead:[self currentListId] completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.navigationController.view
						  text:TGStr_ChatList_Context_MarkAsReadFailed()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[strongSelf reload];
	}];
}

@end
