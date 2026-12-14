#import "TGDirectMessagesDerivation.h"
#import "TDLib.h"
#import "TGDisappearingMedia.h"
#import "TGMessagePreview.h"
#import "TGMessagesDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGDMNonEmpty(NSString *value) {
	return value.length ? value : nil;
}

static NSString *TGDMMediaName(TDMessageContent *content) {
	if (content.kind == TDMessageContentKindMessageDocument)
		return TGDMNonEmpty(((TDMessageDocument *)content).document.fileName);
	if (content.kind == TDMessageContentKindMessageAudio) {
		TDAudio *audio = ((TDMessageAudio *)content).audio;
		NSString *title = TGDMNonEmpty(audio.title);
		NSString *performer = TGDMNonEmpty(audio.performer);
		if (title && performer)
			return [NSString stringWithFormat:@"%@ — %@", title, performer];
		if (title)
			return title;
		if (performer)
			return performer;
		return TGDMNonEmpty(audio.fileName);
	}
	return nil;
}

NSString *TGDirectMessagesPreviewText(TDMessage *message) {
	TDMessageContent *content = message.content;
	if (!content)
		return @"";
	if (TGMessageDisappears(message.rawJSON)) {
		NSString *disappearing = TGDisappearingMediaLabel(content);
		if (disappearing)
			return disappearing;
	}
	NSString *text = TGMessageContentText(content).text;
	if (text.length)
		return text;
	NSString *caption = TGMessageContentCaption(content).text;
	if (caption.length)
		return caption;
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageDocument:
			return TGDMMediaName(content) ?: TGStr_Message_File();
		case TDMessageContentKindMessageAudio:
			return TGDMMediaName(content) ?: TGStr_SharedMedia_CategoryOther();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageWebAppDataSent:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindUnknown:
			break;
	}
	return TGMessageContentKindLabel(content) ?: @"";
}
