#import "AppDelegate+Private.h"
#import "RootViewController.h"
#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGChatService.h"
#import "TGChatViewController.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationManager.h"
#import "TGPasscodeLock.h"
#import "TGStrings.h"
#import "TGTabBar.h"
#import "TGTopicsViewController.h"

@implementation AppDelegate (Notifications)

- (void)notificationManagerDidRequestOpenChat:(TGNotificationManagerDidRequestOpenChatPayload *)payload {
	int64_t chatId = payload.chatId;
	[self openChatFromNotification:chatId];
}

- (void)openPendingNotificationChat {
	if (!self.pendingNotificationChatId)
		return;
	if ([[TGPasscodeLock shared] isLocked])
		return;
	int64_t chatId = self.pendingNotificationChatId;
	int64_t threadId = self.pendingNotificationThreadId;
	self.pendingNotificationChatId = 0;
	self.pendingNotificationThreadId = 0;
	[self openChatFromNotification:chatId focusMessageId:0 threadId:threadId];
}

- (void)openChatFromNotification:(int64_t)chatId {
	[self openChatFromNotification:chatId focusMessageId:0 threadId:0];
}

- (void)openChatFromNotification:(int64_t)chatId focusMessageId:(int64_t)messageId {
	[self openChatFromNotification:chatId focusMessageId:messageId threadId:0];
}

- (void)openChatFromNotification:(int64_t)chatId
				  focusMessageId:(int64_t)messageId
						threadId:(int64_t)threadId {
	if (!chatId)
		return;
	if ([[TGPasscodeLock shared] isLocked]) {
		self.pendingNotificationChatId = chatId;
		self.pendingNotificationThreadId = threadId;
		return;
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		UITabBarController *tabs = (UITabBarController *)self.rootViewController;
		if (![tabs isKindOfClass:UITabBarController.class] || tabs.viewControllers.count < 2) {
			self.pendingNotificationChatId = chatId;
			self.pendingNotificationThreadId = threadId;
			return;
		}

		TDChat *found = [TGChatService chatInfoForId:chatId];

		tabs.selectedIndex = kTabIndexChats;
		UINavigationController *nc = tabs.viewControllers[kTabIndexChats];
		[nc popToRootViewControllerAnimated:NO];

		if ([TGChatService isForumChat:found] && !threadId) {
			TGTopicsViewController *topics = [[TGTopicsViewController alloc] init];
			topics.chatId = chatId;
			topics.chatTitle = found.title;
			if (![RootViewController presentInDetail:topics])
				[nc pushViewController:topics animated:NO];
		} else {
			TGChatViewController *vc = [[TGChatViewController alloc] init];
			vc.chatId = chatId;
			vc.chatTitle = found.title.length ? found.title : TGStr_ChatList_UnnamedChat();
			vc.group = TGChatIsGroup(found);
			vc.focusMessageId = messageId;
			vc.threadId = threadId;
			if (![RootViewController presentInDetail:vc])
				[nc pushViewController:vc animated:NO];
		}

		[[TGNotificationManager shared] clearNotificationsForChat:chatId];
	});
}

@end
