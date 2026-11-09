#import "TDError.h"
#import "TDLib.h"
#import "TGContactsService.h"
#import "TGGroupService.h"
#import "TGGroupInviteLinkOffer.h"
#import "TGStrings.h"
#import "TGClient+Groups.h"
#import "TGClient+Messages.h"
#import "TGLocalization.h"
#import "TGAlertView.h"

static NSString *TGRestrictedUsersOfferMessage(NSArray *userIds, NSDictionary *namesByUserId, BOOL available) {
	if (userIds.count == 1) {
		NSString *name = [namesByUserId objectForKey:[userIds objectAtIndex:0]] ?: @"";
		return available ? TGStr_SendInviteLink_TextAvailableSingleUser(name) : TGStr_SendInviteLink_TextUnavailableSingleUser(name);
	}
	return available
		? TGStr_SendInviteLink_TextAvailableMultipleUsers((NSInteger)userIds.count)
		: TGStr_SendInviteLink_TextUnavailableMultipleUsers((NSInteger)userIds.count);
}

static void TGSendInviteLinkToUsers(NSString *link, NSArray *userIds) {
	TGClient *client = [TGClient shared];
	for (NSNumber *userId in userIds) {
		[TGContactsService privateChatWithUserId:[userId longLongValue] completion:^(TDChat *chat, TDError *error) {
			if (error || !chat.identifier)
				return;
			[client sendText:link toChat:chat.identifier thread:0 savedTopic:0 replyTo:0 options:nil completion:nil];
		}];
	}
}

void TGOfferInviteLinkToRestrictedUsers(UIViewController *presenter,
										 int64_t chatId,
										 NSArray *userIds,
										 NSDictionary *namesByUserId,
										 void (^completion)(void)) {
	__weak UIViewController *weakPresenter = presenter;
	[TGGroupService primaryInviteLinkForGroup:chatId completion:^(TDChatInviteLink *link, TDError *error) {
		if (!weakPresenter)
			return;
		NSString *url = link.inviteLink.length ? link.inviteLink : nil;
		BOOL available = url.length > 0;
		NSString *message = TGRestrictedUsersOfferMessage(userIds, namesByUserId, available);
		if (!available) {
			[[[TGAlertView alloc] initWithTitle:TGStr_SendInviteLink_LinkUnavailableTitle()
										message:message
									   delegate:nil
							  cancelButtonTitle:TGStr_SendInviteLink_ActionClose()
							  otherButtonTitles:nil] show];
			if (completion)
				completion();
			return;
		}
		TGAlertView *offer = [[TGAlertView alloc]
				initWithTitle:TGStr_SendInviteLink_InviteTitle()
					  message:message
			cancelButtonTitle:TGStr_SendInviteLink_ActionSkip()
				okButtonTitle:TGStr_SendInviteLink_ActionInvite()
			  completionBlock:^(bool okPressed) {
				  if (okPressed)
					  TGSendInviteLinkToUsers(url, userIds);
				  if (completion)
					  completion();
			  }];
		[offer show];
	}];
}
