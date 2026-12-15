#import "TGBotAddToChat.h"
#import "TGAccountInfoService.h"
#import "TGChatManagementService.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGChatViewController.h"
#import "TGFriendlyError.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Bots.h"
#import "TGBotService.h"
#import "TGInviteLinkService.h"
#import "TGMessageService.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGClient+Translation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGOldChannelsViewController.h"
#import "TGSettingsService.h"
#import "TGChatService.h"

@implementation TGChatViewController (Alerts)

- (NSString *)textInAlert:(UIAlertView *)alertView {
	return [[alertView textFieldAtIndex:0].text stringByTrimmingCharactersInSet:
				   [NSCharacterSet whitespaceAndNewlineCharacterSet]];
}


- (void)handleBotPasswordAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	NSDictionary *button = self.pendingCallbackButton;
	self.pendingCallbackButton = nil;
	if (!okButtonPressed || !button)
		return;
	NSString *password = [alertView textFieldAtIndex:0].text;
	__weak typeof(self) weakSelf = self;
	[TGBotService pressCallbackButton:button
									inChat:self.chatId
								   message:self.botButtonsMessageId
								  password:password
		completion:^(TDCallbackQueryAnswer *answer, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!answer) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotVerifyPassword() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			[strongSelf showCallbackAnswer:answer];
		}];
}

- (void)handleAllowBotAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	if (!okButtonPressed)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService allowBotToSendMessagesWithBotUserId:[self botChatUserId] completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotAllow() message:TGStr_Login_UnknownError()];
			return;
		}
		[strongSelf showAlertTitle:TGStr_Alert_Title_BotCanMessageYou() message:nil];
	}];
}

- (void)handleBotRequestPhoneAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	if (!okButtonPressed)
		return;
	[TGMessageService sendContactFirstName:[TGAccountInfoService me].firstName
						 lastName:[TGAccountInfoService me].lastName
							phone:[TGAccountInfoService me].phoneNumber
							vcard:@""
						   userId:[TGAccountInfoService me].identifier
						   toChat:self.chatId
						  options:[self sendOptionsDictionary]];
}

- (void)handleBotRequestLocationAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	if (!okButtonPressed)
		return;
	self.locationMode = @"point";
	[self sendCurrentLocation];
}

- (void)addBotFromLink:(NSString *)link anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView {
	__weak typeof(self) weakSelf = self;
	[TGBotAddToChat presentForLink:link
					fromController:self
						anchorRect:anchorRect
						anchorView:anchorView
						completion:^(int64_t addedChatId, TDError *addError) {
							TGChatViewController *strongSelf = weakSelf;
							if (!strongSelf)
								return;
							if (addedChatId) {
								[strongSelf openChatId:addedChatId title:@"" isGroup:YES];
								return;
							}
							if (!addError)
								return;
							NSString *message = [addError.message isEqualToString:@"noChats"]
								? TGStr_Bot_AddToChatNoChats()
								: TGFriendlyErrorText(addError.message, TGStr_Login_UnknownError());
							[strongSelf showAlertTitle:message message:nil];
						}];
}

- (void)startPendingBotLink:(NSString *)link anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView {
	if (!link.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService openBotStartLink:link completion:^(int64_t openedChatId, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (openedChatId) {
			[strongSelf openChatId:openedChatId title:@"Bot" isGroup:NO];
			return;
		}
		if ([error.message isEqualToString:@"pickChat"]) {
			[strongSelf addBotFromLink:link anchorRect:anchorRect anchorView:anchorView];
			return;
		}
		if ([error.message isEqualToString:@"unsupported"]) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:nil];
			return;
		}
		if ([error.message isEqualToString:@"notFound"]) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_UserNotFound() message:nil];
			return;
		}
		[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotStart() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
	}];
}

- (void)handleJoinLinkAlert:(bool)okButtonPressed {
	NSString *invite = self.pendingInviteLink;
	self.pendingInviteLink = nil;
	if (!okButtonPressed || !invite.length)
		return;
	[self joinChatByInviteLinkRetrying:invite];
}

- (void)confirmJoinChatByInviteLink:(NSString *)invite info:(TDChatInviteLinkInfo *)info {
	self.pendingInviteLink = invite;
	NSString *chatTitle = info.title;
	if (!chatTitle.length)
		chatTitle = TGStr_InviteLink_InviteLink();
	BOOL requiresApproval = info.createsJoinRequest;
	NSInteger memberCount = info.memberCount;
	NSString *membersLine = memberCount > 0
		? TGStr_Conversation_StatusMembers(memberCount)
		: nil;
	NSString *action = requiresApproval
		? TGStr_Chat_RequestToJoinPrompt()
		: TGStr_Chat_JoinPrompt();
	NSString *message = membersLine.length
		? [NSString stringWithFormat:@"%@\n%@", membersLine, action]
		: action;
	NSString *confirmTitle = requiresApproval
		? TGStr_MemberRequests_RequestToJoin()
		: TGStr_Channel_JoinChannel();
	__weak typeof(self) weakSelf = self;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:chatTitle
												  message:message
										cancelButtonTitle:TGStr_Common_Cancel()
											okButtonTitle:confirmTitle
										  completionBlock:^(bool okButtonPressed) {
											  [weakSelf handleJoinLinkAlert:okButtonPressed];
										  }];
	[ask show];
}

- (void)joinChatByInviteLinkRetrying:(NSString *)invite {
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService joinChatByInviteLink:invite completion:^(TDChatJoinResult *result, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			if ([error.message isEqualToString:@"CHANNELS_TOO_MUCH"]) {
				strongSelf.pendingInviteLink = invite;
				[strongSelf offerToLeaveAnInactiveChannel];
				return;
			}
			[strongSelf showAlertTitle:TGStr_Alert_Title_Join_CouldNotJoin() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		switch (result.kind) {
			case TDChatJoinResultKindChatJoinResultRequestSent:
				[strongSelf showAlertTitle:TGStr_Alert_Title_RequestSent() message:nil];
				return;
			case TDChatJoinResultKindChatJoinResultGuardBotApprovalRequired:
				[strongSelf showAlertTitle:TGStr_Login_Fee_Verification_Title()
						   message:TGStr_Chat_VerificationRequiredMessage()];
				return;
			case TDChatJoinResultKindChatJoinResultDeclined:
				[strongSelf showAlertTitle:TGStr_Chat_VerificationDeclined()
						   message:TGStr_Chat_VerificationDeclinedMessage()];
				return;
			case TDChatJoinResultKindChatJoinResultSuccess: {
				int64_t joinedChatId = ((TDChatJoinResultSuccess *)result).chatId;
				if (!joinedChatId) {
					[strongSelf showAlertTitle:TGStr_Alert_Title_Join_CouldNotJoin() message:TGStr_Login_UnknownError()];
					return;
				}
				[strongSelf openChatId:joinedChatId title:@"Chat" isGroup:YES];
				return;
			}
			case TDChatJoinResultKindUnknown:
				[strongSelf showAlertTitle:TGStr_Alert_Title_Join_CouldNotJoin() message:TGStr_Login_UnknownError()];
				return;
		}
	}];
}

- (void)offerToLeaveAnInactiveChannel {
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService inactiveSupergroupChatsWithCompletion:^(NSArray *chats, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.pendingInviteLink = nil;
			[strongSelf showAlertTitle:TGStr_Alert_Title_Chat_CouldNotLeaveChannel() message:TGStr_Login_UnknownError()];
			return;
		}
		if (!chats.count) {
			strongSelf.pendingInviteLink = nil;
			[strongSelf showAlertTitle:TGStr_Alert_Title_TooManyChannels() message:TGStr_Join_ChannelsTooMuch()];
			return;
		}
		strongSelf.inactiveChannelsList = chats;
		NSString *invite = strongSelf.pendingInviteLink;
		TGOldChannelsViewController *screen = [[TGOldChannelsViewController alloc] init];
		screen.chats = chats;
		__weak typeof(strongSelf) weakMe = strongSelf;
		screen.onLeft = ^{
			TGChatViewController *inner = weakMe;
			if (!inner)
				return;
			inner.pendingInviteLink = nil;
			[inner joinChatByInviteLinkRetrying:invite];
		};
		[strongSelf.navigationController pushViewController:screen animated:YES];
	}];
}

- (void)handleVenueTitleAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	if (!okButtonPressed) {
		[self cancelLocationFetchTimeout];
		[self.locationManager stopUpdatingLocation];
		self.locationMode = nil;
		self.venuePrefetchedLocation = nil;
		self.venueGeocodedAddress = nil;
		return;
	}
	self.venueTitle = [self textInAlert:alertView];
	if (!self.venueTitle.length) {
		[self showAlertTitle:TGStr_Alert_Title_PlaceNeedsName() message:nil];
		return;
	}
	__block __weak TGAlertView *weakAddress = nil;
	__weak typeof(self) weakSelf = self;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Chat_Place()
												  message:TGStr_Chat_ItsAddress()
										cancelButtonTitle:TGStr_Common_Cancel()
											okButtonTitle:TGStr_MediaPicker_Send()
										  completionBlock:^(bool okButtonPressed) {
											  [weakSelf handleVenueAddressAlert:weakAddress okButtonPressed:okButtonPressed];
										  }];
	weakAddress = ask;
	ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	if (self.venueGeocodedAddress.length)
		[ask textFieldAtIndex:0].text = self.venueGeocodedAddress;
	[ask show];
}

- (void)handleVenueAddressAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	if (!okButtonPressed) {
		self.venueTitle = nil;
		return;
	}
	self.venueAddress = [self textInAlert:alertView];
	if (self.venuePrefetchedLocation) {
		[self sendVenueWithCachedLocation:self.venuePrefetchedLocation];
		return;
	}
	self.locationMode = @"venue";
	[self sendCurrentLocation];
}

- (void)presentAiSuggestion:(NSString *)suggestion original:(NSString *)original title:(NSString *)title {
	if (!suggestion.length)
		return;
	self.pendingAiSuggestion = suggestion;
	NSString *message = [NSString stringWithFormat:@"%@\n%@\n\n%@\n%@",
			TGStr_TextProcessing_OriginalBadge(), original,
			TGStr_TextProcessing_ResultBadge(), suggestion];
	__weak typeof(self) weakSelf = self;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:title
												  message:message
										cancelButtonTitle:TGStr_TextProcessing_ActionClose()
											okButtonTitle:TGStr_TextProcessing_ActionApply()
										  completionBlock:^(bool okButtonPressed) {
											  [weakSelf handleAiSuggestionAlert:okButtonPressed];
										  }];
	[ask show];
}

- (void)handleAiSuggestionAlert:(bool)okButtonPressed {
	NSString *suggestion = self.pendingAiSuggestion;
	self.pendingAiSuggestion = nil;
	if (!okButtonPressed || !suggestion.length)
		return;
	self.input.text = suggestion;
	[self inputChanged];
}

- (void)presentQuoteOutdatedAlertForMessageIds:(NSArray *)messageIds {
	if (!messageIds.count)
		return;
	self.pendingQuoteRetryMessageIds = messageIds;
	__weak typeof(self) weakSelf = self;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Conversation_QuoteOutdatedTitle()
												  message:TGStr_Conversation_QuoteOutdatedText()
										cancelButtonTitle:TGStr_Common_Cancel()
											okButtonTitle:TGStr_Conversation_RetryWithoutQuote()
										  completionBlock:^(bool okButtonPressed) {
											  [weakSelf handleQuoteOutdatedAlert:okButtonPressed];
										  }];
	[ask show];
}

- (void)handleQuoteOutdatedAlert:(bool)okButtonPressed {
	NSArray *messageIds = self.pendingQuoteRetryMessageIds;
	self.pendingQuoteRetryMessageIds = nil;
	if (!okButtonPressed || !messageIds.count)
		return;
	int64_t paidStarCount = 0;
	for (NSNumber *messageId in messageIds) {
		NSInteger row = [self rowForMessageId:messageId.longLongValue];
		TGMessagePresentation *found = (row != NSNotFound) ? [self messageAtRow:row] : nil;
		paidStarCount += found.requiredPaidMessageStarCount;
	}
	__weak typeof(self) weakSelf = self;
	[TGMessageService resendMessagesWithChatId:self.chatId
									messageIds:messageIds
									 dropQuote:YES
								 paidStarCount:paidStarCount
									completion:^(__unused TDMessages *messages, TDError *error) {
								TGChatViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (error)
									[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotSendMessage() message:nil];
								if (strongSelf.selecting)
									[strongSelf endSelection];
								for (NSNumber *messageId in messageIds) {
									[strongSelf.sendStates removeObjectForKey:messageId];
									[strongSelf.sendStatesRequested removeObject:messageId];
								}
								[strongSelf reload];
							}];
}


- (void)showAlertTitle:(NSString *)title message:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:title
						 message:message
		delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)showRecordingFailure {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:TGStr_Chat_CouldNotStartRecording()
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

@end
