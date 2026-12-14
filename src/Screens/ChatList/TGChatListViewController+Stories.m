#import "TGClient+ChatManagement.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatStore.h"
#import "TGSearchBarPin.h"
#import "TGFriendlyError.h"
#import "TGClient+ChatState.h"
#import "TGChatDerivation.h"
#import "TGChatListViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGClient+Account.h"
#import "TGClient+ChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGStoryDerivation.h"
#import "TGClient+Sessions.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Contacts.h"
#import "TGContactsService.h"
#import "TGFolderService.h"
#import "TGSessionsService.h"
#import "TDLib.h"
#import "TGClient+Network.h"
#import "TGClient+SecretChats.h"
#import "TGAccountManager.h"
#import "TGChatViewController.h"
#import "TGFolderEditorViewController.h"
#import "TGPreferenceFlags.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "TGLaunchTiming.h"
#import <QuartzCore/QuartzCore.h>
#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatListArchiveVisibility.h"
#import "TGFlattenContacts.h"
#import "TGPerfSlow.h"
#import "TGChatIdPickerViewController.h"
#import "TGChatCell.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListViewController+Stories.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (Stories)

- (void)handleStoryUpdate:(TGStoryUpdatePayload *)payload {
	if (self.showsArchive)
		return;

	TDUpdateKind kind = payload.update.kind;
	int64_t chatId = 0;
	if (kind == TDUpdateKindUpdateChatActiveStories)
		chatId = ((TDUpdateChatActiveStories *)payload.update).activeStories.chatId;
	else if (kind == TDUpdateKindUpdateStoryPostSucceeded)
		chatId = ((TDUpdateStoryPostSucceeded *)payload.update).story.posterChatId;
	else if (kind == TDUpdateKindUpdateStory)
		chatId = ((TDUpdateStory *)payload.update).story.posterChatId;
	else if (kind == TDUpdateKindUpdateStoryDeleted)
		chatId = ((TDUpdateStoryDeleted *)payload.update).storyPosterChatId;
	if (chatId == 0)
		return;

	[self mergeStoryPosterForChat:chatId attempt:0];
}

- (NSString *)storyTitleForChat:(int64_t)chatId {
	for (TDChat *chat in self.chats) {
		if (chat.identifier == chatId)
			return chat.title;
	}
	NSString *name = chatId > 0 ? [TGContactsService nameForUserId:chatId] : nil;
	return name.length ? name : @"Story";
}

- (NSNumber *)storyPhotoFileIdForChat:(int64_t)chatId {
	for (TDChat *chat in self.chats) {
		if (chat.identifier != chatId)
			continue;
		id fileId = TGChatPhotoFileId(chat, [TGSettingsService savedMessagesChatId]);
		return [fileId isKindOfClass:[NSNumber class]] ? fileId : nil;
	}
	return nil;
}

- (void)mergeStoryPosterForChat:(int64_t)chatId attempt:(NSInteger)attempt {
	if (self.storyProbesPending > 0) {
		if (attempt >= 5)
			return;
		__weak typeof(self) weakSelf = self;
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kChatListDeferredActionDelay * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
				[weakSelf mergeStoryPosterForChat:chatId attempt:(attempt + 1)];
			});
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGStoryService activeStoriesWithChatId:chatId completion:^(TDChatActiveStories *active, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.showsArchive || strongSelf.storyProbesPending > 0)
			return;
		if (!strongSelf.storyPostersById)
			strongSelf.storyPostersById = [NSMutableDictionary dictionary];

		if (error != nil)
			return;
		NSNumber *key = @(chatId);

		if (active.stories.count == 0 || TGStoryActiveIsArchived(active)) {
			if (!strongSelf.storyPostersById[key])
				return;
			[strongSelf.storyPostersById removeObjectForKey:key];
			[strongSelf commitStoryPosters];
			return;
		}

		NSMutableDictionary *poster = [NSMutableDictionary dictionary];
		poster[@"chatId"] = key;
		poster[@"title"] = [strongSelf storyTitleForChat:chatId];
		poster[@"order"] = @(active.order);
		poster[@"unread"] = @(TGStoryActiveHasUnread(active));
		NSNumber *fileId = [strongSelf storyPhotoFileIdForChat:chatId];
		if (fileId)
			poster[@"photoFileId"] = fileId;

		if ([strongSelf.storyPostersById[key] isEqual:poster])
			return;
		strongSelf.storyPostersById[key] = poster;
		[strongSelf commitStoryPosters];
	}];
}

@end
