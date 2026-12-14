#import "TGMessageModel.h"
#import "TGDecodeFault.h"
#import "TDObject+Decode.h"
#import "TGDisappearingMedia.h"
#import "TGMessagePreview.h"
#import "TGMediaPreviewName.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

NSString *const TGMessageModelKey = @"typedMessage";

TDMessage *TGMessageModel(id message) {
	if ([message isKindOfClass:TDMessage.class])
		return message;
	id model = [message isKindOfClass:NSDictionary.class] ? message[TGMessageModelKey] : nil;
	return [model isKindOfClass:TDMessage.class] ? model : nil;
}

TDTextEntity *TGTypedEntityMake(NSInteger offset, NSInteger length, NSDictionary *typeJSON) {
	NSDictionary *json = @{@"@type" : @"textEntity", @"offset" : @((int32_t)offset),
		@"length" : @((int32_t)length), @"type" : typeJSON};
	return [TDTextEntity decodeJSON:json source:TGDecodeSourceLocal];
}

NSDictionary *TGTextEntityTypeJSON(NSString *typeName, NSDictionary *fields) {
	NSMutableDictionary *json = [fields mutableCopy] ?: [NSMutableDictionary dictionary];
	json[@"@type"] = typeName;
	return json;
}

NSArray<TDTextEntity *> *TGTypedEntitiesFromWire(id raw) {
	if (![raw isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray array];
	for (id item in raw) {
		TDTextEntity *entity = [item isKindOfClass:NSDictionary.class] ? [TDTextEntity decodeJSON:item source:TGDecodeSourceUpdate] : nil;
		if (entity.type)
			[out addObject:entity];
	}
	return out;
}

NSArray<TDTextEntity *> *TGShiftedTypedEntities(NSArray<TDTextEntity *> *entities, NSInteger shift) {
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray arrayWithCapacity:entities.count];
	for (TDTextEntity *entity in entities) {
		NSMutableDictionary *json = [entity.rawJSON mutableCopy];
		if (!json)
			continue;
		json[@"offset"] = @((int32_t)(entity.offset + shift));
		TDTextEntity *moved = [TDTextEntity decodeJSON:json source:TGDecodeSourceLocal];
		if (moved)
			[out addObject:moved];
	}
	return out;
}

NSNumber *TGMessagePinnedTargetId(id message) {
	TDMessageContent *content = TGMessageModel(message).content;
	int64_t target = [content isKindOfClass:TDMessagePinMessage.class] ? ((TDMessagePinMessage *)content).messageId : 0;
	return target ? @(target) : nil;
}

static TDMessageChatSetBackground *TGMessageBackgroundChange(id message) {
	TDMessageContent *content = TGMessageModel(message).content;
	return [content isKindOfClass:TDMessageChatSetBackground.class] ? (TDMessageChatSetBackground *)content : nil;
}

NSNumber *TGMessageOldBackgroundId(id message) {
	int64_t old = TGMessageBackgroundChange(message).oldBackgroundMessageId;
	return old ? @(old) : nil;
}

NSNumber *TGMessageBackgroundId(id message) {
	TDBackground *background = TGMessageBackgroundChange(message).background.background;
	return background ? @(background.identifier) : nil;
}

BOOL TGMessageBackgroundOnlyForSelf(id message) {
	return TGMessageBackgroundChange(message).onlyForSelf;
}

NSInteger TGMessageDestructTimer(id message) {
	TDMessageSelfDestructType *type = TGMessageModel(message).selfDestructType;
	return [type isKindOfClass:TDMessageSelfDestructTypeTimer.class] ? ((TDMessageSelfDestructTypeTimer *)type).selfDestructTime : 0;
}

NSString *TGMessageSuggestedPostPrice(id message) {
	TDSuggestedPostPrice *price = TGMessageModel(message).suggestedPostInfo.price;
	if (price.kind == TDSuggestedPostPriceKindSuggestedPostPriceStar)
		return [NSString stringWithFormat:@"%lld stars", ((TDSuggestedPostPriceStar *)price).starCount];
	if (price.kind == TDSuggestedPostPriceKindSuggestedPostPriceGram)
		return [NSString stringWithFormat:@"%.2f TON", ((TDSuggestedPostPriceGram *)price).gramCentCount / 100.0];
	return @"";
}

BOOL TGMessagePaidMediaUnlocked(id content) {
	if (![content isKindOfClass:TDMessagePaidMedia.class])
		return NO;
	for (TDPaidMedia *item in ((TDMessagePaidMedia *)content).media)
		if (item.kind != TDPaidMediaKindPaidMediaPreview)
			return YES;
	return NO;
}

int64_t TGMessageSenderUserId(id message) {
	TDMessageSender *sender = TGMessageModel(message).senderId;
	return [sender isKindOfClass:TDMessageSenderUser.class] ? ((TDMessageSenderUser *)sender).userId : 0;
}

int64_t TGMessageSenderChatId(id message) {
	TDMessageSender *sender = TGMessageModel(message).senderId;
	return [sender isKindOfClass:TDMessageSenderChat.class] ? ((TDMessageSenderChat *)sender).chatId : 0;
}

TDPoll *TGMessagePoll(id message) {
	TDMessageContent *content = TGMessageModel(message).content;
	return [content isKindOfClass:TDMessagePoll.class] ? ((TDMessagePoll *)content).poll : nil;
}

TDFormattedText *TGMessageContentFormattedText(TDMessageContent *content) {
	if ([content isKindOfClass:TDMessageText.class])
		return ((TDMessageText *)content).text;
	if ([content isKindOfClass:TDMessagePhoto.class])
		return ((TDMessagePhoto *)content).caption;
	if ([content isKindOfClass:TDMessageVideo.class])
		return ((TDMessageVideo *)content).caption;
	if ([content isKindOfClass:TDMessageAnimation.class])
		return ((TDMessageAnimation *)content).caption;
	if ([content isKindOfClass:TDMessageAudio.class])
		return ((TDMessageAudio *)content).caption;
	if ([content isKindOfClass:TDMessageDocument.class])
		return ((TDMessageDocument *)content).caption;
	if ([content isKindOfClass:TDMessageVoiceNote.class])
		return ((TDMessageVoiceNote *)content).caption;
	if ([content isKindOfClass:TDMessagePaidMedia.class])
		return ((TDMessagePaidMedia *)content).caption;
	if ([content isKindOfClass:TDMessageGift.class])
		return ((TDMessageGift *)content).text;
	if ([content isKindOfClass:TDMessageGiftedPremium.class])
		return ((TDMessageGiftedPremium *)content).text;
	if ([content isKindOfClass:TDMessageUpgradedGift.class])
		return ((TDMessageUpgradedGift *)content).text;
	if ([content isKindOfClass:TDMessagePremiumGiftCode.class])
		return ((TDMessagePremiumGiftCode *)content).text;
	if ([content isKindOfClass:TDMessagePollOptionAdded.class])
		return ((TDMessagePollOptionAdded *)content).text;
	if ([content isKindOfClass:TDMessagePollOptionDeleted.class])
		return ((TDMessagePollOptionDeleted *)content).text;
	return nil;
}

static NSArray<TDTextEntity *> *TGMessageTypedEntities(NSArray<TDTextEntity *> *entities) {
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray arrayWithCapacity:entities.count];
	for (TDTextEntity *entity in entities)
		if (entity.type)
			[out addObject:entity];
	return out;
}

NSArray<TDTextEntity *> *TGMessageTextEntities(TDMessage *message, NSString *text) {
	TDFormattedText *formatted = TGMessageContentFormattedText(message.content);
	BOOL keeps = formatted.text.length && [text isEqualToString:formatted.text];
	return keeps ? TGMessageTypedEntities(formatted.entities) : @[];
}

NSArray<TDTextEntity *> *TGMessageReplyEntities(TDMessage *message) {
	TDMessageReplyTo *replyTo = message.replyTo;
	if (![replyTo isKindOfClass:TDMessageReplyToMessage.class])
		return @[];
	TDMessageReplyToMessage *reply = (TDMessageReplyToMessage *)replyTo;
	if (reply.quote.text.text.length)
		return TGMessageTypedEntities(reply.quote.text.entities);
	if (!reply.content || TGMediaContentDisappears(reply.content))
		return @[];
	TDFormattedText *body = TGMessageContentFormattedText(reply.content);
	return body.text.length ? TGMessageTypedEntities(body.entities) : @[];
}

NSArray<TDTextEntity *> *TGMessageFactCheckEntities(TDMessage *message) {
	return TGMessageTypedEntities(message.factCheck.text.entities);
}

NSArray<TDTextEntity *> *TGMessagePollExplanationEntities(id message) {
	TDPoll *poll = TGMessagePoll(message);
	TDPollTypeQuiz *quiz = poll.type.kind == TDPollTypeKindPollTypeQuiz ? (TDPollTypeQuiz *)poll.type : nil;
	return TGMessageTypedEntities(quiz.explanation.entities);
}

static TDFormattedText *TGSavedPreviewCaption(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return ((TDMessagePhoto *)content).caption;
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).caption;
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).caption;
		case TDMessageContentKindMessageAudio:
			return ((TDMessageAudio *)content).caption;
		case TDMessageContentKindMessageDocument:
			return ((TDMessageDocument *)content).caption;
		case TDMessageContentKindMessageVoiceNote:
			return ((TDMessageVoiceNote *)content).caption;
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageVideoNote:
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
			return nil;
	}
}

NSString *TGSavedPreview(TDMessage *message) {
	TDMessageContent *content = message.content;
	if (!content)
		return @"";
	if (message.selfDestructType || TGMediaContentDisappears(content)) {
		NSString *disappearing = TGDisappearingMediaLabel(content);
		if (disappearing)
			return disappearing;
	}
	if ([content isKindOfClass:TDMessageText.class]) {
		NSString *body = ((TDMessageText *)content).text.text;
		if (body.length)
			return body;
	}
	NSString *caption = TGSavedPreviewCaption(content).text;
	if (caption.length)
		return caption;
	if (!content.typeName.length)
		return @"";
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageAudio:
			return TGMediaPreviewName(content) ?: TGStr_SharedMedia_CategoryOther();
		case TDMessageContentKindMessageDocument:
			return TGMediaPreviewName(content) ?: TGStr_Message_File();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageAnimatedEmoji:
			return ((TDMessageAnimatedEmoji *)content).emoji ?: TGStr_Message_Emoji();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageVenue:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageDice: {
			NSString *emoji = ((TDMessageDice *)content).emoji;
			return emoji.length ? emoji : TGStr_Message_Dice();
		}
		case TDMessageContentKindMessageGame: {
			NSString *gameTitle = ((TDMessageGame *)content).game.title;
			return gameTitle.length ? gameTitle : TGStr_Message_Game();
		}
		case TDMessageContentKindMessageInvoice: {
			NSString *productTitle = ((TDMessageInvoice *)content).productInfo.title;
			return productTitle.length ? productTitle : TGStr_Watch_Message_Invoice();
		}
		case TDMessageContentKindMessageStory:
			return TGStr_Message_Story();
		case TDMessageContentKindMessagePaidMedia:
			return TGStr_Message_PaidMedia();
		case TDMessageContentKindMessageChecklist: {
			NSString *checklistTitle = ((TDMessageChecklist *)content).list.title.text;
			return checklistTitle.length ? checklistTitle : TGStr_Attachment_Todo();
		}
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Attachment_Article();
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageStakeDice:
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
