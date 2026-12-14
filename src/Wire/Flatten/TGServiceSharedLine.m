#import "TGServiceSharedLine.h"
#import "TDLib.h"
#import "TGDecodeFault.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGSharedLineString(NSString *value) {
	return value.length ? value : nil;
}

static NSString *TGSharedUserName(TDSharedUser *user) {
	NSString *first = TGSharedLineString(user.firstName);
	NSString *last = TGSharedLineString(user.lastName);
	if (first && last)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	if (first)
		return first;
	if (last)
		return last;
	NSString *username = TGSharedLineString(user.username);
	return username ? [@"@" stringByAppendingString:username] : nil;
}

static NSString *TGSharedUsersName(NSArray<TDSharedUser *> *users) {
	NSMutableArray *names = [NSMutableArray array];
	for (TDSharedUser *user in users) {
		NSString *name = TGSharedUserName(user);
		if (name)
			[names addObject:name];
	}
	return names.count ? [names componentsJoinedByString:@", "] : nil;
}

static NSString *TGBotWriteAccessLine(TDBotWriteAccessAllowReason *reason) {
	switch (reason.kind) {
		case TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonLaunchedWebApp:
		case TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonAcceptedRequest:
			return TGStr_Notification_BotWriteAllowedRequest();
		case TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonConnectedWebsite: {
			NSString *domain = TGSharedLineString(((TDBotWriteAccessAllowReasonConnectedWebsite *)reason).domainName);
			if (domain)
				return TGStr_Notification_BotWriteAllowedWebsite(domain);
			break;
		}
		case TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonAddedToAttachmentMenu:
			break;
		case TDBotWriteAccessAllowReasonKindUnknown:
			[TGDecodeFault reportTypeName:@"TDBotWriteAccessAllowReason" source:TGDecodeSourceLocal reason:@"bot write access reason has no known kind"];
			break;
	}
	return TGStr_Notification_BotWriteAllowedMenu();
}

NSString *TGServiceSharedLine(TDMessageContent *content, NSString *botName) {
	NSString *bot = TGSharedLineString(botName) ?: TGStr_Chat_ServiceBot();
	switch (content.kind) {
		case TDMessageContentKindMessageUsersShared: {
			NSString *shared = TGSharedUsersName(((TDMessageUsersShared *)content).users);
			return shared ? TGStr_Notification_RequestedPeer(shared, bot) : nil;
		}
		case TDMessageContentKindMessageChatShared: {
			NSString *title = TGSharedLineString(((TDMessageChatShared *)content).chat.title);
			return title ? TGStr_Notification_RequestedPeer(title, bot) : nil;
		}
		case TDMessageContentKindMessageBotWriteAccessAllowed:
			return TGBotWriteAccessLine(((TDMessageBotWriteAccessAllowed *)content).reason);
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageAnimatedEmoji: case TDMessageContentKindMessageAnimation: case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageCall: case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost: case TDMessageContentKindMessageChatChangePhoto: case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatDeleteMember: case TDMessageContentKindMessageChatDeletePhoto: case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatHasProtectedContentToggled: case TDMessageContentKindMessageChatJoinByLink: case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity: case TDMessageContentKindMessageChatOwnerChanged: case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatRemovedFromCommunity: case TDMessageContentKindMessageChatSetBackground: case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatSetTheme: case TDMessageContentKindMessageChatUpgradeFrom: case TDMessageContentKindMessageChatUpgradeTo: case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded: case TDMessageContentKindMessageChecklistTasksDone: case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered: case TDMessageContentKindMessageCustomServiceAction: case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged: case TDMessageContentKindMessageDocument: case TDMessageContentKindMessageExpiredPhoto: case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote: case TDMessageContentKindMessageExpiredVoiceNote: case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited: case TDMessageContentKindMessageForumTopicIsClosedToggled: case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame: case TDMessageContentKindMessageGameScore: case TDMessageContentKindMessageGift: case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium: case TDMessageContentKindMessageGiftedStars: case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated: case TDMessageContentKindMessageGiveawayPrizeStars: case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants: case TDMessageContentKindMessageInvoice: case TDMessageContentKindMessageLiveLocation: case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated: case TDMessageContentKindMessagePaidMedia: case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded: case TDMessageContentKindMessagePassportDataReceived: case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded: case TDMessageContentKindMessagePaymentSuccessful: case TDMessageContentKindMessagePaymentSuccessfulBot: case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessagePinMessage: case TDMessageContentKindMessagePoll: case TDMessageContentKindMessagePollOptionAdded: case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode: case TDMessageContentKindMessageProximityAlertTriggered: case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage: case TDMessageContentKindMessageScreenshotTaken: case TDMessageContentKindMessageStakeDice: case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageStory: case TDMessageContentKindMessageSuggestBirthdate: case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved: case TDMessageContentKindMessageSuggestedPostDeclined: case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded: case TDMessageContentKindMessageSuggestProfilePhoto: case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText: case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported: case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected: case TDMessageContentKindMessageVenue: case TDMessageContentKindMessageVideo: case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled: case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageVideoNote: case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageWebAppDataReceived: case TDMessageContentKindMessageWebAppDataSent:
			return nil;
	}
}
