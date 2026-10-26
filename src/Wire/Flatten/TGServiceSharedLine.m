#import "TGServiceSharedLine.h"
#import "TDMessageContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import "TDBotWriteAccessAllowReason.h"

static NSString *TGSharedLineString(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : nil;
}

static NSString *TGSharedUserName(NSDictionary *user) {
	if (![user isKindOfClass:[NSDictionary class]])
		return nil;
	NSString *first = TGSharedLineString(TGFlattenDictOf(user)[@"first_name"]);
	NSString *last = TGSharedLineString(TGFlattenDictOf(user)[@"last_name"]);
	if (first && last)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	if (first)
		return first;
	if (last)
		return last;
	NSString *username = TGSharedLineString(TGFlattenDictOf(user)[@"username"]);
	return username ? [@"@" stringByAppendingString:username] : nil;
}

static NSString *TGSharedUsersName(NSArray *users) {
	if (![users isKindOfClass:[NSArray class]] || ![TGFlattenCollectionOf(users) count])
		return nil;
	NSMutableArray *names = [NSMutableArray array];
	for (NSDictionary *user in TGFlattenCollectionOf(users)) {
		NSString *name = TGSharedUserName(user);
		if (name)
			[names addObject:name];
	}
	if (![TGFlattenCollectionOf(names) count])
		return nil;
	return [names componentsJoinedByString:@", "];
}

static NSString *TGBotWriteAccessLine(NSDictionary *content) {
	NSString *reason = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"@type"]);
	if (TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonLaunchedWebApp ||
		TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonAcceptedRequest)
		return TGStr_Notification_BotWriteAllowedRequest();
	if (TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonConnectedWebsite) {
		NSString *domain = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"domain_name"]);
		if (domain)
			return TGStr_Notification_BotWriteAllowedWebsite(domain);
	}
	return TGStr_Notification_BotWriteAllowedMenu();
}

NSString *TGServiceSharedLine(NSDictionary *content, NSString *ctype, NSString *botName) {
	if (![content isKindOfClass:[NSDictionary class]] || !TGFlattenLength(ctype))
		return nil;
	NSString *bot = TGSharedLineString(botName) ?: TGStr_Chat_ServiceBot();

	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageUsersShared: {
			NSString *shared = TGSharedUsersName(TGFlattenDictOf(content)[@"users"]);
			if (!shared)
				return nil;
			return TGStr_Notification_RequestedPeer(shared, bot);
		}
		case TDMessageContentKindMessageChatShared: {
			NSString *title = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"chat"])[@"title"]);
			if (!title)
				return nil;
			return TGStr_Notification_RequestedPeer(title, bot);
		}
		case TDMessageContentKindMessageBotWriteAccessAllowed:
			return TGBotWriteAccessLine(content);
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return nil;
}
