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
@implementation TGChatListViewController (Navigation)

- (BOOL)splitLayoutActive {
	return [RootViewController isSplitLayoutActive];
}

- (void)presentChatController:(UIViewController *)controller {
	if (![self splitLayoutActive]) {
		[self.navigationController pushViewController:controller animated:YES];
		return;
	}
	if (![RootViewController presentInDetail:controller])
		[self.navigationController pushViewController:controller animated:YES];
}

- (void)openSavedMessages {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId)
		return;
	if ([TGPreferences savedMessagesShowsTopics]) {
		[self.navigationController pushViewController:
				[[TGSavedMessagesViewController alloc] init]
											 animated:YES];
		return;
	}
	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGSavedMessagesTitle();
	[self presentChatController:vc];
}

- (void)startNewMessage {
	TGContactsViewController *contacts = [[TGContactsViewController alloc] init];
	contacts.title = TGStr_Compose_NewMessage();
	contacts.pickerMode = YES;
	[self.navigationController pushViewController:contacts animated:YES];
}

- (NSArray *)headerRows {
	return @[];
}

- (void)openArchive {
	TGChatListViewController *archive = [[TGChatListViewController alloc] init];
	archive.showsArchive = YES;
	[self.navigationController pushViewController:archive animated:YES];
}

- (TGChatListId)currentListId {
	if (self.showsArchive)
		return TGChatListArchive;
	if (self.folderId != 0)
		return (TGChatListId)self.folderId;
	return TGChatListMain;
}

- (void)openFolderManagement {
	TGFolderListViewController *folders = [[TGFolderListViewController alloc] init];
	[self.navigationController pushViewController:folders animated:YES];
}

@end
