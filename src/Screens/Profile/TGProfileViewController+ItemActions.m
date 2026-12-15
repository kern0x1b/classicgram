#import "TGProfileViewControllerInternal.h"
#import "TGProfileListBridge.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGContactsService.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileSectionMetrics.h"
#import "TGProfileStyle.h"
#import "TGTableScreen.h"
#import "TGUserDisplayNameStore.h"
#import "TGProfileService.h"
#import "TGStoryService.h"
#import "TGContactsService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGLottieView.h"
#import "TGIcons.h"
#import "TGCallViewController.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGChatViewController.h"
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGHexColour.h"
#import "TDAudio.h"
#import "TDFile.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGProfileViewControllerListCategories.h"

@implementation TGProfileViewController (ItemActions)

- (NSArray *)actionItems {
	NSMutableArray *items = [NSMutableArray array];
	if (self.userId) {
		[items addObject:@{@"title" : TGStr_UserInfo_SendMessage(), @"action" : @(TGProfileActionMessage)}];
		if (self.contact)
			[items addObject:@{@"title" : TGStr_UserInfo_ShareContact(), @"action" : @(TGProfileActionShare)}];
		else
			[items addObject:@{@"title" : TGStr_UserInfo_AddContact(), @"action" : @(TGProfileActionAdd)}];
		if (!self.isBot && self.canCall) {
			[items addObject:@{@"title" : TGStr_PeerInfo_ButtonCall(), @"action" : @(TGProfileActionCall), @"disabled" : @(self.blocked)}];
			if (self.canVideoCall)
				[items addObject:@{@"title" : TGStr_ContactList_Context_VideoCall(), @"action" : @(TGProfileActionVideo), @"disabled" : @(self.blocked)}];
		}
	} else if (self.chatId) {
		if (self.canListMembers)
			[items addObject:@{@"title" : TGStr_GroupInfo_AddParticipant(), @"action" : @(TGProfileActionAddMember)}];
		[items addObject:@{@"title" : TGStr_Group_LeaveGroup(), @"action" : @(TGProfileActionLeave)}];
	}
	if (self.onSearchTapped && self.chatId)
		[items addObject:@{@"title" : TGStr_Conversation_ContextMenuSearchMessages(), @"action" : @(TGProfileActionSearch)}];
	[items addObject:@{@"title" : TGStr_PeerInfo_ButtonMore(), @"action" : @(TGProfileActionMore)}];
	self.actionNames = items;
	return items;
}

- (void)performAction:(TGProfileAction)action anchor:(UIView *)anchor {
	[self anchorSheetToView:anchor];
	switch (action) {
		case TGProfileActionNone:
			return;
		case TGProfileActionStory:
			[self postStoryTapped];
			return;
		case TGProfileActionMessage:
			[self openConversation];
			return;
		case TGProfileActionAdd:
			[self runMoreAction:TGProfileMoreActionAddContact anchor:anchor];
			return;
		case TGProfileActionShare:
			[self runMoreAction:TGProfileMoreActionShareContact anchor:anchor];
			return;
		case TGProfileActionAddMember:
			if (self.navigationController)
				[self pushGroupMembersInto:self.navigationController adminsFirst:NO];
			return;
		case TGProfileActionLeave:
			[self confirmLeaveGroupFromView:anchor];
			return;
		case TGProfileActionCall:
		case TGProfileActionVideo:
			if (!self.userId)
				return;
			if (self.blocked) {
				[self showToast:TGStr_Toast_CannotCallBlockedUser()];
				return;
			}
			[TGCallViewController presentForUserId:self.userId
											  name:self.name
											  outgoing:YES
											 video:action == TGProfileActionVideo];
			return;
		case TGProfileActionSearch:
			if (self.onSearchTapped)
				self.onSearchTapped();
			return;
		case TGProfileActionMore:
			[self showMoreMenuFrom:anchor];
			return;
	}
}

- (void)updateMuteButton {
	[self refreshScreen];
}

- (void)setNotificationsOn:(BOOL)on {
	if (!self.chatId)
		return;
	self.muted = !on;
	[TGProfileService setChat:self.chatId muted:self.muted];
}

- (void)openConversation {
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	NSString *name = TGProfileText(self.name);
	if (self.chatId) {
		for (UIViewController *controller in navigation.viewControllers) {
			if ([controller isKindOfClass:[TGChatViewController class]] && ((TGChatViewController *)controller).chatId == self.chatId) {
				[navigation popToViewController:controller animated:YES];
				return;
			}
		}
		TGChatViewController *chat = [[TGChatViewController alloc] init];
		chat.chatId = self.chatId;
		chat.chatTitle = name;
		[navigation pushViewController:chat animated:YES];
		return;
	}
	if (!self.userId)
		return;
	int64_t userId = self.userId;
	__weak typeof(self) weakSelf = self;
	void (^openChat)(NSInteger) = ^(NSInteger paidStarCount) {
		[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
			if (!chatId)
				return;
			TGChatViewController *chat = [[TGChatViewController alloc] init];
			chat.chatId = chatId;
			chat.chatTitle = name;
			chat.paidMessageStarCount = paidStarCount;
			[navigation pushViewController:chat animated:YES];
		}];
	};
	[TGProfileService canSendMessageToUser:userId completion:^(BOOL canSend, BOOL isPaid, NSInteger starCount, NSString *blockReason, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!canSend && ![blockReason isEqualToString:@"deleted"]) {
			NSString *restrictedName = name.length ? name : TGStr_Attachment_Contact();
			NSString *message = TGStr_Chat_ToastMessagingRestrictedToPremium_Text(restrictedName);
			TGAlertView *refused = [[TGAlertView alloc]
					initWithTitle:nil
						  message:message
						 delegate:nil
					cancelButtonTitle:TGStr_Common_OK()
					otherButtonTitles:nil];
			[refused show];
			return;
		}
		if (isPaid && starCount > 0) {
			NSString *contactName = strongSelf.name.length ? strongSelf.name : TGStr_Attachment_Contact();
			NSString *starsText = TGStr_Chat_PaidMessage_Confirm_Text_Stars(starCount);
			NSString *messagesText = TGStr_Chat_PaidMessage_Confirm_Text_Messages(1);
			NSString *message = TGStr_Chat_PaidMessage_Confirm_Single_Text(contactName, starsText, starsText, messagesText);
			NSString *payTitle = TGStr_Chat_PaidMessage_Confirm_PayForMessage(1);
			TGAlertView *confirm = [[TGAlertView alloc]
					initWithTitle:TGStr_Chat_PaidMessage_Confirm_Title()
						  message:message
				cancelButtonTitle:TGStr_Common_Cancel()
					okButtonTitle:payTitle
				  completionBlock:^(bool okButtonPressed) {
					  if (okButtonPressed)
						  openChat(starCount);
				  }];
			[confirm show];
			return;
		}
		openChat(0);
	}];
}

#pragma mark section metrics

@end
