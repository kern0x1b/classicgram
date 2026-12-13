#import "TGSearchDerivation.h"
#import "TDLib.h"
#import "TGDisappearingMedia.h"
#import "TGMessagePreview.h"
#import "TGLocalization.h"
#import "TGMessagesDerivation.h"
#import "TGStrings.h"

NSString *TGSearchTextForContent(TDMessageContent *content) {
	if (!content)
		return @"";
	if (TGMediaContentDisappears(content)) {
		NSString *disappearing = TGDisappearingMediaLabel(content);
		if (disappearing)
			return disappearing;
	}
	NSString *text = TGMessageContentText(content).text;
	if (text)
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
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageCall:
			return TGStr_Conversation_Call();
		case TDMessageContentKindMessageDocument: {
			NSString *name = ((TDMessageDocument *)content).document.fileName;
			return name.length ? name : TGStr_Message_File();
		}
		case TDMessageContentKindMessageAudio: {
			NSString *title = ((TDMessageAudio *)content).audio.title;
			return title.length ? title : TGStr_SharedMedia_CategoryOther();
		}
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageInvoice:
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

NSNumber *TGSearchPhotoIdForContent(TDMessageContent *content) {
	if (!content)
		return nil;
	TDThumbnail *thumbnail = nil;
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto: {
			TDPhotoSize *largest = ((TDMessagePhoto *)content).photo.sizes.lastObject;
			return largest.photo ? @(largest.photo.identifier) : nil;
		}
		case TDMessageContentKindMessageVideo:
			thumbnail = ((TDMessageVideo *)content).video.thumbnail;
			break;
		case TDMessageContentKindMessageVideoNote:
			thumbnail = ((TDMessageVideoNote *)content).videoNote.thumbnail;
			break;
		case TDMessageContentKindMessageAnimation:
			thumbnail = ((TDMessageAnimation *)content).animation.thumbnail;
			break;
		case TDMessageContentKindMessageDocument:
			thumbnail = ((TDMessageDocument *)content).document.thumbnail;
			break;
		case TDMessageContentKindMessageSticker:
			thumbnail = ((TDMessageSticker *)content).sticker.thumbnail;
			break;
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessagePoll:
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
	return thumbnail.file ? @(thumbnail.file.identifier) : nil;
}
