#import "TGBotAddToChat.h"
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

- (void)handlePastePhotoAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
		self.pendingPastedImage = nil;
		return;
	}
	[self sendPendingPastedImage];
}

- (void)handleBotPasswordAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSDictionary *button = self.pendingCallbackButton;
	self.pendingCallbackButton = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !button)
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
				[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			[strongSelf showCallbackAnswer:answer];
		}];
}

- (void)handleAllowBotAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService allowBotToSendMessagesWithBotUserId:[self botChatUserId] completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGStr_Login_UnknownError()];
			return;
		}
		[strongSelf showAlertTitle:TGStr_Alert_Title_BotCanMessageYou() message:nil];
	}];
}

- (void)handleBotRequestPhoneAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	TGClient *client = [TGClient shared];
	[TGMessageService sendContactFirstName:client.me.firstName
						 lastName:client.me.lastName
							phone:client.me.phoneNumber
							vcard:@""
						   userId:client.me.identifier
						   toChat:self.chatId
						  options:[self sendOptionsDictionary]];
}

- (void)handleBotRequestLocationAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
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
		[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
	}];
}

- (void)handleBotStartAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *link = self.pendingBotStartLink;
	self.pendingBotStartLink = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !link.length)
		return;
	[self startPendingBotLink:link anchorRect:CGRectZero anchorView:nil];
}

- (void)handleJoinLinkAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *invite = self.pendingInviteLink;
	self.pendingInviteLink = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !invite.length)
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
	TGAlertView *ask = [TGAlertView alloc];
	ask = [ask initWithTitle:chatTitle
					 message:message
					delegate:self
		   cancelButtonTitle:TGStr_Common_Cancel()
		   otherButtonTitles:confirmTitle, nil];
	ask.tag = kJoinLinkAlertTag;
	[ask show];
}

- (void)handleAddLanguagePackAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *packId = self.pendingLanguagePackId;
	self.pendingLanguagePackId = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !packId.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService applyLanguagePack:packId completion:^(BOOL success, BOOL packNotFound) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!success) {
			if (packNotFound) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_LanguageNotSupported() message:nil];
			} else {
				[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGStr_Login_UnknownError()];
			}
			return;
		}
		[TGSnackbar showInView:strongSelf.view text:TGStr_ApplyLanguage_ApplySuccess() seconds:3 onCommit:nil];
	}];
}

- (void)joinChatByInviteLinkRetrying:(NSString *)invite {
	__weak typeof(self) weakSelf = self;
	[TGInviteLinkService joinChatByInviteLink:invite completion:^(TDChatJoinResult *result, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			if ([error.message isEqualToString:@"CHANNELS_TOO_MUCH"]) {
				strongSelf.pendingInviteLink = invite;
				[strongSelf offerToLeaveAnInactiveChannel];
				return;
			}
			[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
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
					[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGStr_Login_UnknownError()];
					return;
				}
				[strongSelf openChatId:joinedChatId title:@"Chat" isGroup:YES];
				return;
			}
			case TDChatJoinResultKindUnknown:
				[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGStr_Login_UnknownError()];
				return;
		}
	}];
}

- (void)offerToLeaveAnInactiveChannel {
	__weak typeof(self) weakSelf = self;
	[TGChatService inactiveSupergroupChatsWithCompletion:^(NSArray *chats, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.pendingInviteLink = nil;
			[strongSelf showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGStr_Login_UnknownError()];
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

- (void)handleVenueTitleAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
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
	UIAlertView *ask = [[TGAlertView alloc]
			initWithTitle:TGStr_Chat_Place()
				  message:TGStr_Chat_ItsAddress()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_MediaPicker_Send(), nil];
	ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	if (self.venueGeocodedAddress.length)
		[ask textFieldAtIndex:0].text = self.venueGeocodedAddress;
	ask.tag = kVenueAddressAlertTag;
	[ask show];
}

- (void)handleVenueAddressAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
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
	UIAlertView *ask = [[TGAlertView alloc]
			initWithTitle:title
				  message:message
				 delegate:self
		cancelButtonTitle:TGStr_TextProcessing_ActionClose()
		otherButtonTitles:TGStr_TextProcessing_ActionApply(), nil];
	ask.tag = kAiSuggestionAlertTag;
	[ask show];
}

- (void)handleAiSuggestionAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *suggestion = self.pendingAiSuggestion;
	self.pendingAiSuggestion = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !suggestion.length)
		return;
	self.input.text = suggestion;
	[self inputChanged];
}

- (void)presentQuoteOutdatedAlertForMessageIds:(NSArray *)messageIds {
	if (!messageIds.count)
		return;
	self.pendingQuoteRetryMessageIds = messageIds;
	UIAlertView *ask = [[TGAlertView alloc]
			initWithTitle:TGStr_Conversation_QuoteOutdatedTitle()
					message:TGStr_Conversation_QuoteOutdatedText()
				   delegate:self
		  cancelButtonTitle:TGStr_Common_Cancel()
		  otherButtonTitles:TGStr_Conversation_RetryWithoutQuote(), nil];
	ask.tag = kQuoteOutdatedAlertTag;
	[ask show];
}

- (void)handleQuoteOutdatedAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSArray *messageIds = self.pendingQuoteRetryMessageIds;
	self.pendingQuoteRetryMessageIds = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !messageIds.count)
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

- (void)handleReportTextAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (!self.reportTextOptional && buttonIndex == alertView.cancelButtonIndex)
		return;
	BOOL wantsText = self.reportTextOptional ? (buttonIndex == 1) : (buttonIndex != alertView.cancelButtonIndex);
	NSString *text = @"";
	if (wantsText)
		text = [alertView textFieldAtIndex:0].text;
	[self reportMessages:self.reportMessageIds
				 optionId:self.reportTextOptionId
					 text:text];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kPastePhotoAlertTag) {
		[self handlePastePhotoAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kBotPasswordAlertTag) {
		[self handleBotPasswordAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kAllowBotAlertTag) {
		[self handleAllowBotAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kBotStartAlertTag) {
		[self handleBotStartAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kBotRequestPhoneAlertTag) {
		[self handleBotRequestPhoneAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kBotRequestLocationAlertTag) {
		[self handleBotRequestLocationAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kJoinLinkAlertTag) {
		[self handleJoinLinkAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kAddLanguagePackAlertTag) {
		[self handleAddLanguagePackAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kVenueTitleAlertTag) {
		[self handleVenueTitleAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kVenueAddressAlertTag) {
		[self handleVenueAddressAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kAiSuggestionAlertTag) {
		[self handleAiSuggestionAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kChecklistAddAlertTag) {
		[self handleChecklistAddAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kPollAddOptionAlertTag) {
		[self handlePollAddOptionAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kChecklistEditAlertTag) {
		[self handleChecklistEditAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kActionBarReportAlertTag) {
		if (buttonIndex != alertView.cancelButtonIndex)
			[self performActionBarReportSpam];
		return;
	}
	if (alertView.tag == kActionBarSharePhoneAlertTag) {
		if (buttonIndex != alertView.cancelButtonIndex)
			[self performActionBarSharePhoneNumber];
		return;
	}
	if (alertView.tag == kFactCheckAlertTag) {
		[self handleFactCheckAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kApprovePostAlertTag) {
		if (buttonIndex != alertView.cancelButtonIndex)
			[self performApproveSuggestedPost];
		return;
	}
	if (alertView.tag == kDeclinePostAlertTag) {
		if (buttonIndex == alertView.cancelButtonIndex)
			return;
		NSString *comment = [alertView textFieldAtIndex:0].text;
		[self performDeclineSuggestedPostWithComment:comment];
		return;
	}
	if (alertView.tag == kSuggestPostPriceAlertTag) {
		if (buttonIndex == alertView.cancelButtonIndex)
			return;
		NSString *priceText = [alertView textFieldAtIndex:0].text;
		self.suggestPostStarCount = MAX(0, [priceText longLongValue]);
		[self showSuggestPostTimingSheet];
		return;
	}
	if (alertView.tag == kQuoteOutdatedAlertTag) {
		[self handleQuoteOutdatedAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kWallpaperRevertAlertTag) {
		[self handleWallpaperRevertAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag != kReportTextAlertTag)
		return;
	[self handleReportTextAlert:alertView buttonIndex:buttonIndex];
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
