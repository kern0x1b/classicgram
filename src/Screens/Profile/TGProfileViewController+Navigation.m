#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGListBackground.h"
#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGroupCallViewController.h"
#import "TGChatBackgroundViewController.h"
#import "TGChatThemeViewController.h"
#import "TGGroupMembersViewController.h"
#import "TGInviteLinksViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGStoriesViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGImageRender.h"
#import "TGProfileViewControllerDirectMessagesCategories.h"

@implementation TGProfileViewController (Navigation)

- (void)pushUsernamesInto:(UINavigationController *)navigation {
	if (![self.activeUsernames isKindOfClass:[NSArray class]] || ![self.disabledUsernames isKindOfClass:[NSArray class]]
		|| (self.editableUsername && ![self.editableUsername isKindOfClass:[NSString class]])) {
		[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Error_UnreadableData() cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil completionBlock:nil] show];
		return;
	}
	TGSupergroupUsernamesViewController *screen = [[TGSupergroupUsernamesViewController alloc]
		   initWithChatId:self.chatId
		  activeUsernames:self.activeUsernames
		disabledUsernames:self.disabledUsernames
		 editableUsername:self.editableUsername];
	__weak typeof(self) weakSelf = self;
	screen.onChanged = ^(NSArray *active, NSArray *disabled) {
		weakSelf.activeUsernames = active;
		weakSelf.disabledUsernames = disabled;
		[weakSelf rebuildManageRows];
	};
	[navigation pushViewController:screen animated:YES];
}

- (void)pushGroupMembersInto:(UINavigationController *)navigation
				 adminsFirst:(BOOL)adminsFirst {
	TGGroupMembersViewController *members =
		[[TGGroupMembersViewController alloc] init];
	members.chatId = self.chatId;
	members.initialMode = adminsFirst ? 1 : 0;
	__weak typeof(self) weakSelf = self;
	members.onChatUpgraded = ^(int64_t newChatId) {
		[weakSelf applyUpgradedChatId:newChatId];
	};
	[navigation pushViewController:members animated:YES];
}

- (void)pushInviteLinksInto:(UINavigationController *)navigation {
	TGInviteLinksViewController *links =
		[[TGInviteLinksViewController alloc] initWithChatId:self.chatId];
	[navigation pushViewController:links animated:YES];
}

- (void)pushGroupCallInto:(UINavigationController *)navigation {
	TGGroupCallViewController *screen = [[TGGroupCallViewController alloc]
		initWithChatId:self.chatId
		   groupCallId:self.videoChatGroupCallId
				 title:self.groupTitle];
	[navigation pushViewController:screen animated:YES];
}

- (void)pushChatEventsInto:(UINavigationController *)navigation {
	TGChatEventsViewController *events =
		[[TGChatEventsViewController alloc] initWithChatId:self.chatId];
	events.chatTitle = TGProfileText(self.name);
	[navigation pushViewController:events animated:YES];
}

- (void)pushStatisticsInto:(UINavigationController *)navigation {
	TGProfileStatisticsViewController *stats =
		[[TGProfileStatisticsViewController alloc] init];
	stats.chatId = self.chatId;
	stats.channelChat = self.channelChat;
	[navigation pushViewController:stats animated:YES];
}

- (void)pushBoostsInto:(UINavigationController *)navigation {
	TGProfileBoostsViewController *boosts = [[TGProfileBoostsViewController alloc] init];
	boosts.chatId = self.chatId;
	boosts.channel = self.channelChat;
	[navigation pushViewController:boosts animated:YES];
}

- (void)pushPermissionsInto:(UINavigationController *)navigation {
	TGProfilePermissionsController *permissions =
		[[TGProfilePermissionsController alloc] init];
	permissions.chatId = self.chatId;
	[navigation pushViewController:permissions animated:YES];
}

- (void)openStoriesList {
	if (!self.userId || !self.navigationController)
		return;
	NSDictionary *me = [TGContactsService me];
	int64_t myId = [me isKindOfClass:[NSDictionary class]]
		? TGProfileInt64(me[@"id"])
		: 0;
	if (myId && myId == self.userId) {
		[TGStoriesViewController pushMyStoriesFrom:self];
		return;
	}
	[TGStoriesViewController pushStoriesOfChat:self.userId
										  name:TGProfileText(self.name) ?: TGStr_PeerInfo_PaneStories()
										  from:self];
}

- (void)openSecretChatInfo {
	if (!self.chatId || !self.navigationController)
		return;
	UIViewController *info = [TGContactsViewController
		secretChatInfoForChat:self.chatId
					   userId:self.userId
						 name:TGProfileText(self.name)];
	[self.navigationController pushViewController:info animated:YES];
}

- (void)openChatBackground {
	if (!self.chatId || !self.navigationController)
		return;
	TGChatBackgroundViewController *screen = [[TGChatBackgroundViewController alloc]
		initWithChatId:self.chatId
				 title:TGProfileText(self.name)];
	[self.navigationController pushViewController:screen animated:YES];
}

- (void)openChatTheme {
	if (!self.chatId || !self.navigationController)
		return;
	TGChatThemeViewController *screen = [[TGChatThemeViewController alloc]
		initWithChatId:self.chatId
				 title:TGProfileText(self.name)];
	[self.navigationController pushViewController:screen animated:YES];
}

- (void)startSecretChat {
	if (!self.userId)
		return;
	UINavigationController *navigation = self.navigationController;
	NSString *name = TGProfileText(self.name);
	__weak typeof(self) weakSelf = self;
	[TGSecretChatService createSecretChatWithUser:self.userId
									   completion:^(TDChat *createdChat, __unused TDSecretChat *secret, TDError *error) {
										   if (error) {
											   [weakSelf showToast:TGStr_Login_UnknownError()];
											   return;
										   }
										   TGChatViewController *chat = [[TGChatViewController alloc] init];
										   chat.chatId = createdChat.identifier;
										   chat.chatTitle = name;
										   [navigation pushViewController:chat animated:YES];
									   }];
}

- (void)openCommonGroups {
	if (!self.userId || !self.navigationController)
		return;
	TGProfileCommonGroupsController *list = [[TGProfileCommonGroupsController alloc] init];
	list.userId = self.userId;
	list.chats = self.commonGroups;
	[self.navigationController pushViewController:list animated:YES];
}

@end
