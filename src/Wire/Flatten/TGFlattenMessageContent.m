#import "TGFlattenMessageContent.h"
#import "TGBase64.h"
#import "TDMessageContent.h"
#import "TDLib.h"
#import "TGFlattenValues.h"

static NSDictionary *TGFMCDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSArray *TGFMCArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

static NSString *TGFMCString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

static NSNumber *TGFMCNumber(id value) {
	return [value isKindOfClass:[NSNumber class]] ? value : @0;
}

const NSInteger kSelfDestructViewOnce = -1;

TDMessageSelfDestructType *TGMCSelfDestruct(NSInteger seconds) {
	if (seconds == kSelfDestructViewOnce)
		return [[TDMessageSelfDestructTypeImmediately alloc] init];
	if (seconds <= 0)
		return nil;
	return [[TDMessageSelfDestructTypeTimer alloc] initWithSelfDestructTime:(int32_t)seconds];
}

BOOL TGMCHasMediaInfo(NSDictionary *message) {
	NSDictionary *content = TGFMCDict(TGFlattenDictOf(message)[@"content"]);
	if (![TGFlattenCollectionOf(content) count])
		return NO;
	switch (TDMessageContentKindForTypeName(TGFMCString(TGFlattenDictOf(content)[@"@type"]))) {
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji:
			return YES;
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageBotWriteAccessAllowed: case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddedToCommunity: case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto: case TDMessageContentKindMessageChatChangeTitle: case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto: case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink: case TDMessageContentKindMessageChatJoinByRequest: case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged: case TDMessageContentKindMessageChatOwnerLeft: case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground: case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared: case TDMessageContentKindMessageChatUpgradeFrom: case TDMessageContentKindMessageChatUpgradeTo: case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded: case TDMessageContentKindMessageChecklistTasksDone: case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered: case TDMessageContentKindMessageCustomServiceAction: case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged: case TDMessageContentKindMessageExpiredPhoto: case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote: case TDMessageContentKindMessageExpiredVoiceNote: case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited: case TDMessageContentKindMessageForumTopicIsClosedToggled: case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame: case TDMessageContentKindMessageGameScore: case TDMessageContentKindMessageGift: case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium: case TDMessageContentKindMessageGiftedStars: case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated: case TDMessageContentKindMessageGiveawayPrizeStars: case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants: case TDMessageContentKindMessageInvoice: case TDMessageContentKindMessageLiveLocation: case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated: case TDMessageContentKindMessagePaidMedia: case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded: case TDMessageContentKindMessagePassportDataReceived: case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded: case TDMessageContentKindMessagePaymentSuccessful: case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePinMessage: case TDMessageContentKindMessagePoll: case TDMessageContentKindMessagePollOptionAdded: case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode: case TDMessageContentKindMessageProximityAlertTriggered: case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage: case TDMessageContentKindMessageScreenshotTaken: case TDMessageContentKindMessageStakeDice: case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageSuggestBirthdate: case TDMessageContentKindMessageSuggestedPostApprovalFailed: case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined: case TDMessageContentKindMessageSuggestedPostPaid: case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSuggestProfilePhoto: case TDMessageContentKindMessageSupergroupChatCreate: case TDMessageContentKindMessageText: case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer: case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVenue: case TDMessageContentKindMessageVideoChatEnded: case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageWebAppDataReceived: case TDMessageContentKindMessageWebAppDataSent:
			return NO;
	}
}
