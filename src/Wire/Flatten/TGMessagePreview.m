#import "TGMessagePreview.h"
#import "TGFlattenContext.h"
#import "TGServiceLine.h"
#import "TGDisappearingMedia.h"
#import "TGStringTruncation.h"
#import "TGDurationText.h"
#import "TGDateUtils.h"
#import "TGTDLibInt64.h"
#import "TGServiceSharedLine.h"
#import "TGMediaPreviewName.h"
#import "TGBase64.h"
#import "TGClient+MessageContent.h"
#import "TGChatDerivation.h"
#import "TGPageBlocks.h"
#import "TGPaymentsDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGFlattenValues.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"
#import "TGMessagesDerivation.h"

static NSString *TGMessageContentKindNameLabel(TDMessageContentKind contentKind, TDMessageContent *typed);

NSString *TGMessageContentKindLabel(TDMessageContent *typed) {
	NSString *disappearing = TGMediaContentDisappears(typed) ? TGDisappearingMediaLabel(typed) : nil;
	if (disappearing)
		return disappearing;
	return TGMessageContentKindNameLabel(typed.kind, typed);
}

static NSString *TGMessageContentKindNameLabel(TDMessageContentKind contentKind, TDMessageContent *typed) {
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll: {
			NSString *question = ((TDMessagePoll *)typed).poll.question.text;
			return TGFlattenLength(question) ? question : TGStr_Watch_Message_Poll();
		}
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageVenue:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageChecklist:
			return TGStr_Attachment_Todo();
		case TDMessageContentKindMessageCall:
			return TGServiceCallTitle((TDMessageCall *)typed, NO);
		case TDMessageContentKindMessageGroupCall:
			return TGServiceGroupCallTitle((TDMessageGroupCall *)typed, NO);
		case TDMessageContentKindMessageStory:
			return TGStr_Message_Story();
		case TDMessageContentKindMessageGame:
			return TGStr_Message_Game();
		case TDMessageContentKindMessageInvoice: {
			NSString *productTitle = ((TDMessageInvoice *)typed).productInfo.title;
			return TGFlattenLength(productTitle) ? productTitle : TGStr_Watch_Message_Invoice();
		}
		case TDMessageContentKindMessageDice:
			return ((TDMessageDice *)typed).emoji ?: TGStr_Message_Dice();
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Attachment_Article();
		case TDMessageContentKindMessageExpiredPhoto:
			return TGStr_Message_ImageExpired();
		case TDMessageContentKindMessageExpiredVideo:
			return TGStr_Message_VideoExpired();
		case TDMessageContentKindMessageExpiredVoiceNote:
			return TGStr_Message_VoiceMessageExpired();
		case TDMessageContentKindMessageExpiredVideoNote:
			return TGStr_Message_VideoMessageExpired();
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageAudio:
			return TGMediaPreviewName(typed) ?: TGStr_Message_File();
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji: {
			NSString *emoji = contentKind == TDMessageContentKindMessageSticker
				? ((TDMessageSticker *)typed).sticker.emoji
				: ((TDMessageAnimatedEmoji *)typed).emoji;
			if (TGFlattenLength(emoji))
				return TGStr_Message_StickerText(emoji);
			return TGStr_Message_Sticker();
		}
		case TDMessageContentKindMessagePaidMedia:
			return TGStr_Message_PaidMedia();
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
			return TGUnsupportedMessageTextValue();
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageChatAddedToCommunity: case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto: case TDMessageContentKindMessageChatChangeTitle: case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto: case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink: case TDMessageContentKindMessageChatJoinByRequest: case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged: case TDMessageContentKindMessageChatOwnerLeft: case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground: case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared: case TDMessageContentKindMessageChatUpgradeFrom: case TDMessageContentKindMessageChatUpgradeTo: case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone: case TDMessageContentKindMessageContactRegistered: case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDirectMessagePriceChanged: case TDMessageContentKindMessageForumTopicCreated: case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled: case TDMessageContentKindMessageForumTopicIsHiddenToggled: case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift: case TDMessageContentKindMessageGiftedGrams: case TDMessageContentKindMessageGiftedPremium: case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayCompleted: case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars: case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageManagedBotCreated: case TDMessageContentKindMessagePaidMessagePriceChanged: case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived: case TDMessageContentKindMessagePassportDataSent: case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful: case TDMessageContentKindMessagePaymentSuccessfulBot: case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePollOptionAdded: case TDMessageContentKindMessagePollOptionDeleted: case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered: case TDMessageContentKindMessageRefundedUpgradedGift: case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice: case TDMessageContentKindMessageSuggestBirthdate: case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved: case TDMessageContentKindMessageSuggestedPostDeclined: case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded: case TDMessageContentKindMessageSuggestProfilePhoto: case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText: case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected: case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled: case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return nil;
}

BOOL TGMessageKindTakesCaption(TDMessageContentKind kind) {
	return kind == TDMessageContentKindMessagePhoto || kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageAnimation || kind == TDMessageContentKindMessageDocument ||
		kind == TDMessageContentKindMessageAudio || kind == TDMessageContentKindMessageVoiceNote;
}

NSString *TGMessageKindLabel(TDMessageContentKind kind) {
	if (kind == TDMessageContentKindUnknown)
		return nil;
	return TGMessageContentKindNameLabel(kind, nil);
}

NSString *TGMessagePreview(TDMessage *message, TGFlattenContext *context) {
	TDMessageContent *typed = message.content;
	TDMessageContentKind contentKind = typed.kind;
	if (TGFlattenLength(message.restrictionInfo.restrictionReason))
		return message.restrictionInfo.restrictionReason;
	if (contentKind == TDMessageContentKindMessageText)
		return ((TDMessageText *)typed).text.text ?: @"";

	NSString *disappearingLabel = TGMessageDisappearsTyped(message) ? TGDisappearingMediaLabel(typed) : nil;
	if (disappearingLabel)
		return disappearingLabel;

	NSString *caption = TGMessageContentCaption(typed).text;
	if (TGFlattenLength(caption))
		return caption;

	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageDocument: {
			NSString *name = ((TDMessageDocument *)typed).document.fileName;
			return TGFlattenLength(name) ? name : TGStr_Message_File();
		}
		case TDMessageContentKindMessageAudio: {
			NSString *title = ((TDMessageAudio *)typed).audio.title;
			return TGFlattenLength(title) ? title : TGStr_SharedMedia_CategoryOther();
		}
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessagePaidMedia:
			return TGStr_Message_PaidMedia();
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
			return TGUnsupportedMessageTextValue();
		case TDMessageContentKindMessageAnimatedEmoji:
			return ((TDMessageAnimatedEmoji *)typed).emoji ?: TGStr_Message_Emoji();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessageVenue:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageCall:
			return TGServiceCallLine((TDMessageCall *)typed, message.isOutgoing);
		case TDMessageContentKindMessageGroupCall:
			return TGServiceGroupCallLine((TDMessageGroupCall *)typed, message.isOutgoing);
		case TDMessageContentKindMessagePoll: {
			NSString *question = ((TDMessagePoll *)typed).poll.question.text;
			return TGFlattenLength(question) ? question : TGStr_Watch_Message_Poll();
		}
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Attachment_Article();
		case TDMessageContentKindMessageDice: {
			NSString *emoji = ((TDMessageDice *)typed).emoji;
			return TGFlattenLength(emoji) ? emoji : TGStr_Message_Dice();
		}
		case TDMessageContentKindMessageGame: {
			NSString *title = ((TDMessageGame *)typed).game.title;
			return TGFlattenLength(title) ? title : TGStr_Message_Game();
		}
		case TDMessageContentKindMessageInvoice: {
			NSString *productTitle = ((TDMessageInvoice *)typed).productInfo.title;
			return TGFlattenLength(productTitle) ? productTitle : TGStr_Watch_Message_Invoice();
		}
		case TDMessageContentKindMessageStory:
			return TGStr_Message_Story();
		case TDMessageContentKindMessageChecklist: {
			NSString *title = ((TDMessageChecklist *)typed).list.title.text;
			return TGFlattenLength(title) ? title : TGStr_Attachment_Todo();
		}
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageExpiredVideoNote:
			return [[TGClient shared] placeholderTextForContentKind:contentKind];
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageChatAddedToCommunity: case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto: case TDMessageContentKindMessageChatChangeTitle: case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto: case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink: case TDMessageContentKindMessageChatJoinByRequest: case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged: case TDMessageContentKindMessageChatOwnerLeft: case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground: case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared: case TDMessageContentKindMessageChatUpgradeFrom: case TDMessageContentKindMessageChatUpgradeTo: case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone: case TDMessageContentKindMessageContactRegistered: case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDirectMessagePriceChanged: case TDMessageContentKindMessageForumTopicCreated: case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled: case TDMessageContentKindMessageForumTopicIsHiddenToggled: case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift: case TDMessageContentKindMessageGiftedGrams: case TDMessageContentKindMessageGiftedPremium: case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayCompleted: case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars: case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageManagedBotCreated: case TDMessageContentKindMessagePaidMessagePriceChanged: case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived: case TDMessageContentKindMessagePassportDataSent: case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful: case TDMessageContentKindMessagePaymentSuccessfulBot: case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePollOptionAdded: case TDMessageContentKindMessagePollOptionDeleted: case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered: case TDMessageContentKindMessageRefundedUpgradedGift: case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice: case TDMessageContentKindMessageSuggestBirthdate: case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved: case TDMessageContentKindMessageSuggestedPostDeclined: case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded: case TDMessageContentKindMessageSuggestProfilePhoto: case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText: case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected: case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled: case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}

	int64_t previewActorId = TGServiceTypedSenderId(message.senderId);
	NSString *previewActor = previewActorId
		? (context.userName ? context.userName(previewActorId) : nil)
		: nil;
	if (!TGFlattenLength(previewActor))
		previewActor = TGServiceTitleForChat(context, previewActorId);
	TDChat *previewChat = context.chatsById[@(message.chatId)];
	NSString *serviceLine = TGServiceLine(context, message,
		TGFlattenLength(previewActor) ? previewActor : TGStr_Premium_GiftedTitle_Someone(),
		TGFlattenLength(previewActor) > 0, message.isOutgoing,
		TGChatIsChannel(previewChat), TGChatIsSecret(previewChat));
	if (serviceLine)
		return serviceLine;

	return contentKind != TDMessageContentKindUnknown ? TGUnsupportedMessageTextValue() : @"";
}
