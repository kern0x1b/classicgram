#import "TGFlattenForums.h"
#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
#import "TGLocalization.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TDNotificationType.h"
#import "TDMessageTopic.h"
#import "TGFlattenValues.h"

NSString *TGForumsMessagePreview(NSDictionary *message) {
	if (![message isKindOfClass:NSDictionary.class])
		return @"";
	NSDictionary *content = TGFlattenDictOf(message)[@"content"];
	if (![content isKindOfClass:NSDictionary.class])
		return @"";
	NSString *type = TGFlattenStringOf(TGFlattenDictOf(content)[@"@type"]);
	if (![type isKindOfClass:NSString.class])
		return @"";
	if (TGMessageDisappears(message)) {
		NSString *disappearing = TGDisappearingMediaLabel(type);
		if (disappearing)
			return disappearing;
	}
	NSDictionary *text = TGFlattenDictOf(content)[@"text"];
	if ([text isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(text)[@"text"];
		if ([body isKindOfClass:NSString.class])
			return body;
	}
	NSDictionary *caption = TGFlattenDictOf(content)[@"caption"];
	if ([caption isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(caption)[@"text"];
		if ([body isKindOfClass:NSString.class] && TGFlattenLength(body))
			return body;
	}
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGL(@"Message.Photo", @"Photo");
		case TDMessageContentKindMessageVideo:
			return TGL(@"Message.Video", @"Video");
		case TDMessageContentKindMessageVideoNote:
			return TGL(@"Message.VideoMessage", @"Video Message");
		case TDMessageContentKindMessageVoiceNote:
			return TGL(@"Message.Audio", @"Voice message");
		case TDMessageContentKindMessageAudio:
			return TGL(@"SharedMedia.CategoryOther", @"Audio");
		case TDMessageContentKindMessageDocument:
			return TGL(@"Message.File", @"File");
		case TDMessageContentKindMessageSticker:
			return TGL(@"Message.Sticker", @"Sticker");
		case TDMessageContentKindMessageAnimation:
			return TGL(@"Message.Animation", @"GIF");
		case TDMessageContentKindMessageLocation:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageContact:
			return TGL(@"Message.Contact", @"Contact");
		case TDMessageContentKindMessagePoll:
			return TGL(@"Watch.Message.Poll", @"Poll");
		case TDMessageContentKindMessageForumTopicCreated:
			return TGL(@"Notification.ForumTopicCreated", @"Topic created");
		case TDMessageContentKindMessageForumTopicEdited: {
			NSString *name = TGFlattenDictOf(content)[@"name"];
			if ([name isKindOfClass:NSString.class] && TGFlattenLength(name))
				return [NSString stringWithFormat:
						TGL(@"Notification.ForumTopicRenamed", @"Topic renamed to \"%@\""),
					name];
			if (TGFlattenBool(TGFlattenDictOf(content)[@"edit_icon_custom_emoji_id"]))
				return TGL(@"Notification.ForumTopicIconOnlyChanged", @"Topic icon changed");
			return @"";
		}
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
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
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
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
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice:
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
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return TGMessageContentKindLabel(content) ?: @"";
}

int32_t TGForumsTopicIdForNotification(NSDictionary *notification) {
	if (![notification isKindOfClass:NSDictionary.class])
		return 0;
	NSDictionary *type = TGFlattenDictOf(notification)[@"type"];
	if (![type isKindOfClass:NSDictionary.class])
		return 0;
	if (TDNotificationTypeKindForTypeName(TGFlattenDictOf(type)[@"@type"]) != TDNotificationTypeKindNotificationTypeNewMessage)
		return 0;
	NSDictionary *message = TGFlattenDictOf(type)[@"message"];
	if (![message isKindOfClass:NSDictionary.class])
		return 0;
	NSDictionary *topicId = TGFlattenDictOf(message)[@"topic_id"];
	if (![topicId isKindOfClass:NSDictionary.class])
		return 0;
	if (TDMessageTopicKindForTypeName(TGFlattenDictOf(topicId)[@"@type"]) != TDMessageTopicKindMessageTopicForum)
		return 0;
	return (int32_t)TGFlattenLongLong(TGFlattenDictOf(topicId)[@"forum_topic_id"]);
}

static NSNumber *TGForumsInt64(id value) {
	if ([value isKindOfClass:NSNumber.class])
		return value;
	if ([value isKindOfClass:NSString.class])
		return [NSNumber numberWithLongLong:TGFlattenLongLong(value)];
	return [NSNumber numberWithLongLong:0];
}

NSDictionary *TGForumsFlattenTopic(NSDictionary *topic, int64_t chatId) {
	if (![topic isKindOfClass:NSDictionary.class])
		return nil;
	NSDictionary *info = TGFlattenDictOf(topic)[@"info"];
	if (![info isKindOfClass:NSDictionary.class])
		return nil;
	NSDictionary *icon = TGFlattenDictOf(info)[@"icon"];
	if (![icon isKindOfClass:NSDictionary.class])
		icon = [NSDictionary dictionary];
	NSDictionary *last = TGFlattenDictOf(topic)[@"last_message"];
	if (![last isKindOfClass:NSDictionary.class])
		last = nil;
	NSDictionary *creator = TGFlattenDictOf(info)[@"creator_id"];
	if (![creator isKindOfClass:NSDictionary.class])
		creator = [NSDictionary dictionary];
	NSDictionary *settings = TGFlattenDictOf(topic)[@"notification_settings"];
	if (![settings isKindOfClass:NSDictionary.class])
		settings = [NSDictionary dictionary];

	NSNumber *topicId = TGFlattenDictOf(info)[@"forum_topic_id"];
	if (![topicId isKindOfClass:NSNumber.class])
		topicId = @(0);
	NSNumber *ownerId = TGFlattenDictOf(info)[@"chat_id"];
	if (![ownerId isKindOfClass:NSNumber.class])
		ownerId = @(chatId);
	NSString *name = TGFlattenDictOf(info)[@"name"];
	if (![name isKindOfClass:NSString.class])
		name = @"";

	BOOL creatorIsChat = TDMessageSenderKindForTypeName(TGFlattenDictOf(creator)[@"@type"]) == TDMessageSenderKindMessageSenderChat;
	NSNumber *creatorId = creatorIsChat ? TGFlattenDictOf(creator)[@"chat_id"] : TGFlattenDictOf(creator)[@"user_id"];
	if (![creatorId isKindOfClass:NSNumber.class])
		creatorId = @(0);

	return [NSDictionary dictionaryWithObjectsAndKeys:
			topicId, @"topicId",
		topicId, @"threadId",
		ownerId, @"chatId",
		name, @"name",
		TGForumsMessagePreview(last) ?: @"", @"text",
		TGFlattenDictOf(last)[@"date"] ?: @(0), @"date",
		TGFlattenDictOf(topic)[@"unread_count"] ?: @(0), @"unread",
		TGFlattenDictOf(topic)[@"unread_mention_count"] ?: @(0), @"unreadMentions",
		TGFlattenDictOf(topic)[@"unread_reaction_count"] ?: @(0), @"unreadReactions",
		@(TGFlattenBool(TGFlattenDictOf(info)[@"is_general"])), @"isGeneral",
		@(TGFlattenBool(TGFlattenDictOf(info)[@"is_closed"])), @"isClosed",
		@(TGFlattenBool(TGFlattenDictOf(info)[@"is_hidden"])), @"isHidden",
		@(TGFlattenBool(TGFlattenDictOf(topic)[@"is_pinned"])), @"isPinned",
		@(TGFlattenBool(TGFlattenDictOf(info)[@"is_outgoing"])), @"isOutgoing",
		TGFlattenDictOf(icon)[@"color"] ?: @(0), @"iconColor",
		TGForumsInt64(TGFlattenDictOf(icon)[@"custom_emoji_id"]), @"iconEmojiId",
		TGFlattenDictOf(settings)[@"mute_for"] ?: @(0), @"muteFor",
		TGFlattenDictOf(info)[@"creation_date"] ?: @(0), @"creationDate",
		creatorId, @"creatorId",
		@(creatorIsChat), @"creatorIsChat",
		TGForumsInt64(TGFlattenDictOf(topic)[@"order"]), @"order",
		nil];
}
