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
#import "TGChatListViewController+Observers.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (Observers)

- (void)installThemeObserver {
	__weak typeof(self) weakSelf = self;
	self.themeObserver = [TGThemeChanged observeOnMainQueue:^{
		[TGIcons flush];
		TGTheme *theme = [TGTheme shared];
		[theme styleNavigationBar:weakSelf.navigationController.navigationBar];
		weakSelf.tableView.backgroundColor = [theme listBackgroundColour];
		weakSelf.view.layer.backgroundColor = [theme listBackgroundColour].CGColor;
		weakSelf.tableView.separatorColor = [theme separatorColour];
		[weakSelf applySeparatorStyle];
		[theme styleTabBar:weakSelf.tabBarController.tabBar];
		[weakSelf styleSearchBar];
		[weakSelf applyTitleView];
		[weakSelf updateEditingChrome];
		[weakSelf rebuildTableHeader];
		[weakSelf refreshScreen];
	}];
}

- (void)installFolderObserver {
	if (self.showsArchive)
		return;
	__weak typeof(self) weakSelf = self;
	self.folderObserver = [TGChatFoldersDidChange observeOnMainQueue:^{
		[weakSelf foldersChanged];
	}];
	[TGFolderService beginObservingFolderChanges];

	self.folderLayoutObserver = [TGPreferenceChatListLayoutChanged observeOnMainQueue:^{
		[weakSelf folderLayoutChanged];
	}];
}

- (void)installUnreadMessageCountObserver {
	__weak typeof(self) weakSelf = self;
	self.unreadMessageCountObserver = [TGUnreadMessageCountDidChange observeObject:nil queue:[NSOperationQueue mainQueue] block:^(TGUnreadMessageCountDidChangePayload *payload) {
		[weakSelf handleUnreadMessageCountUpdate:payload];
	}];
}

- (void)installUnreadChatCountObserver {
	__weak typeof(self) weakSelf = self;
	self.unreadChatCountObserver = [TGUnreadChatCountDidChange observeObject:nil queue:[NSOperationQueue mainQueue] block:^(TGUnreadChatCountDidChangePayload *payload) {
		[weakSelf handleUnreadChatCountUpdate:payload];
	}];
}

- (void)installUnconfirmedSessionObserver {
	__weak typeof(self) weakSelf = self;
	self.unconfirmedSessionObserver = [TGUnconfirmedSessionDidChange observeOnMainQueue:^(TGUnconfirmedSessionDidChangePayload *payload) {
		[weakSelf fetchUnconfirmedSession];
	}];
}

- (void)installSecretChatStateObserver {
	__weak typeof(self) weakSelf = self;
	self.secretChatStateObserver = [TGSecretChatStateDidChange observeOnMainQueue:^(TGSecretChatStateDidChangePayload *payload) {
		[weakSelf secretChatStateNotificationReceived:payload];
	}];
}

- (void)installStoryObserver {
	__weak typeof(self) weakSelf = self;
	self.storyObserver = [TGStoryUpdate observeOnMainQueue:^(TGStoryUpdatePayload *payload) {
		[weakSelf handleStoryUpdate:payload];
	}];
}

- (void)installClientHandlers {
	if (self.chatsChangedObserver)
		return;
	__weak typeof(self) weakSelf = self;
	self.chatsChangedObserver = [TGChatsDidChange observeOnMainQueue:^{
		[weakSelf reload];
		TGChatListViewController *strongSelf = weakSelf;
		if ([strongSelf.tabBarController isKindOfClass:[RootViewController class]])
			[(RootViewController *)strongSelf.tabBarController updateUnreadBadge];
	}];
	self.unreadBadgesObserver = [TGChatUnreadMentionsDidChange observeOnMainQueue:^(TGChatUnreadMentionsDidChangePayload *payload) {
		[weakSelf reload];
	}];
	self.unreadReactionsObserver = [TGChatUnreadReactionsDidChange observeOnMainQueue:^(TGChatUnreadReactionsDidChangePayload *payload) {
		[weakSelf reload];
	}];
	self.connectionStateObserver = [TGConnectionStateDidChange
		observeOnMainQueue:^(TGConnectionStateDidChangePayload *payload) {
			TGChatListViewController *strongSelf = weakSelf;
			strongSelf.connectionText = payload.title;
			[strongSelf applyTitleView];
			[strongSelf updateEmptyState];
		}];
	self.accountSwitchObserver = [TGAccountDidSwitch observeOnMainQueue:^{
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf buildRowCaches];
		[strongSelf rebuildTableHeader];
		[strongSelf reload];
	}];
}

- (void)installBirthdayObserver {
	__weak typeof(self) weakSelf = self;
	self.birthdayObserver = [TGCloseBirthdaysDidChange observeOnMainQueue:^{
		[weakSelf handleCloseBirthdaysUpdate];
	}];
}

@end
