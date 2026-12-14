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
#import "TGChatListViewController+SessionReview.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (SessionReview)

- (void)refreshUnconfirmedSession {
	if (self.showsArchive)
		return;
	static NSTimeInterval lastSweep = 0;
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - lastSweep < 30.0)
		return;
	lastSweep = now;
	[self fetchUnconfirmedSession];
}

- (void)fetchUnconfirmedSession {
	if (self.showsArchive)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSessionsService activeSessionsWithCompletion:^(TDSessions *sessions, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		TDSession *first = nil;
		for (TDSession *session in sessions.sessions) {
			if (session.isUnconfirmed) {
				first = session;
				break;
			}
		}
		TDSession *previous = strongSelf.unconfirmedSession;
		BOOL changed = (previous == nil) != (first == nil) || (first != nil && previous.identifier != first.identifier);
		strongSelf.unconfirmedSession = first;
		if (changed)
			[strongSelf rebuildTableHeader];
	}];
}

- (void)confirmNewLogin {
	TDSession *previousSession = self.unconfirmedSession;
	self.unconfirmedSession = nil;
	[self rebuildTableHeader];
	if (!previousSession)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSessionsService confirmSessionWithSessionId:previousSession.identifier completion:^(BOOL ok, __unused TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || ok)
			return;
		strongSelf.unconfirmedSession = previousSession;
		[strongSelf rebuildTableHeader];
		[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_Session() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
	}];
}

- (void)terminateNewLogin {
	TDSession *previousSession = self.unconfirmedSession;
	self.unconfirmedSession = nil;
	[self rebuildTableHeader];
	if (!previousSession)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSessionsService terminateSessionWithSessionId:previousSession.identifier completion:^(BOOL ok, __unused TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || ok)
			return;
		strongSelf.unconfirmedSession = previousSession;
		[strongSelf rebuildTableHeader];
		[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_EndSession() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
	}];
}

@end
