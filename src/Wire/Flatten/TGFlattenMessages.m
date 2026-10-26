#import "TGFlattenMessages.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenSavedMessages.h"
#import "TGResultIsError.h"
#import "TGLocalization.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TDMessageSendingState.h"
#import "TDTextEntityType.h"
#import "TGFlattenValues.h"
#import <math.h>

static NSDictionary *TGMsgDictOf(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGMsgStringOf(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

BOOL TGMsgLooksLikeMp3(NSString *mimeType, NSString *fileName) {
	if ([TGFlattenStringOf(mimeType) isEqualToString:@"audio/mpeg"] || [TGFlattenStringOf(mimeType) isEqualToString:@"audio/mp3"])
		return YES;
	return [TGFlattenStringOf(fileName.pathExtension.lowercaseString) isEqualToString:@"mp3"];
}

NSString *TGMsgNotificationSoundPathFromRaw(NSDictionary *message) {
	NSDictionary *content = TGMsgDictOf(TGFlattenDictOf(message)[@"content"]);
	NSString *kind = TGMsgStringOf(TGFlattenDictOf(content)[@"@type"]);
	NSDictionary *media = nil;
	NSString *fileKey = nil;
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
	switch (contentKind) {
		case TDMessageContentKindMessageAudio: {
			media = TGMsgDictOf(TGFlattenDictOf(content)[@"audio"]);
			fileKey = @"audio";
			break;
		}
		case TDMessageContentKindMessageDocument: {
			media = TGMsgDictOf(TGFlattenDictOf(content)[@"document"]);
			fileKey = @"document";
			break;
		}
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAnimation:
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
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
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
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			return nil;
	}
	if (!media)
		return nil;

	NSString *mimeType = TGMsgStringOf(TGFlattenDictOf(media)[@"mime_type"]);
	NSString *fileName = TGMsgStringOf(TGFlattenDictOf(media)[@"file_name"]);
	if (!TGMsgLooksLikeMp3(mimeType, fileName))
		return nil;
	if (TGFlattenDouble(TGFlattenDictOf(media)[@"duration"]) >= 60)
		return nil;

	NSDictionary *file = TGMsgDictOf(media[fileKey]);
	if (TGFlattenLongLong(TGFlattenDictOf(file)[@"size"]) >= 1024 * 1024)
		return nil;
	NSDictionary *local = TGMsgDictOf(TGFlattenDictOf(file)[@"local"]);
	if (!TGFlattenBool(TGFlattenDictOf(local)[@"is_downloading_completed"]))
		return nil;
	NSString *path = TGMsgStringOf(TGFlattenDictOf(local)[@"path"]);
	return TGFlattenLength(path) ? path : nil;
}

NSDictionary *TGMsgSendOptions(NSDictionary *options) {
	NSMutableDictionary *out = [@{
		@"@type" : @"messageSendOptions",
		@"disable_notification" : @(TGFlattenBool(TGFlattenDictOf(options)[@"silent"])),
		@"protect_content" : @(TGFlattenBool(TGFlattenDictOf(options)[@"protect"])),
		@"from_background" : @NO,
	} mutableCopy];

	NSTimeInterval sendDate = TGFlattenDouble(TGFlattenDictOf(options)[@"sendDate"]);
	if (sendDate > 0)
		out[@"scheduling_state"] = @{@"@type" : @"messageSchedulingStateSendAtDate",
			@"send_date" : @((int32_t)sendDate)};
	else if (TGFlattenBool(TGFlattenDictOf(options)[@"whenOnline"]))
		out[@"scheduling_state"] = @{@"@type" : @"messageSchedulingStateSendWhenOnline"};

	int64_t effectId = TGFlattenLongLong(TGFlattenDictOf(options)[@"effectId"]);
	if (effectId)
		out[@"effect_id"] = @(effectId);

	int64_t paidStarCount = TGFlattenLongLong(TGFlattenDictOf(options)[@"paidStarCount"]);
	if (paidStarCount > 0) {
		NSInteger messageCount = TGFlattenInteger(TGFlattenDictOf(options)[@"paidStarMessageCount"]);
		if (messageCount < 1)
			messageCount = 1;
		out[@"paid_message_star_count"] = @(paidStarCount * messageCount);
	}

	return out;
}

BOOL TGMsgCanReactTo(NSDictionary *reactions) {
	if (TGResultIsError(reactions))
		return NO;
	if ([TGFlattenDictOf(reactions)[@"unavailability_reason"] isKindOfClass:NSDictionary.class])
		return NO;
	for (NSString *key in TGFlattenCollectionOf(@[ @"top_reactions", @"recent_reactions", @"popular_reactions" ])) {
		NSArray *list = reactions[key];
		if ([list isKindOfClass:NSArray.class] && [TGFlattenCollectionOf(list) count])
			return YES;
	}
	return NO;
}

NSDictionary *TGMsgBrief(NSDictionary *m) {
	if (![m isKindOfClass:NSDictionary.class])
		return nil;

	NSDictionary *content = [TGFlattenDictOf(m)[@"content"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"content"]
		: @{};
	NSString *ctype = [TGFlattenDictOf(content)[@"@type"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(content)[@"@type"]
		: @"";

	NSString *text = @"";
	if (TGMessageDisappears(m)) {
		text = TGDisappearingMediaLabel(ctype) ?: @"";
	} else {
		NSDictionary *body = [TGFlattenDictOf(content)[@"text"] isKindOfClass:NSDictionary.class]
			? TGFlattenDictOf(content)[@"text"]
			: ([TGFlattenDictOf(content)[@"caption"] isKindOfClass:NSDictionary.class]
					  ? TGFlattenDictOf(content)[@"caption"]
					  : nil);
		if ([TGFlattenDictOf(body)[@"text"] isKindOfClass:NSString.class])
			text = TGFlattenDictOf(body)[@"text"];
	}

	NSNumber *senderId = @0;
	NSNumber *senderChatId = @0;
	NSDictionary *sender = [TGFlattenDictOf(m)[@"sender_id"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"sender_id"]
		: nil;
	if (TDMessageSenderKindForTypeName(TGFlattenDictOf(sender)[@"@type"]) == TDMessageSenderKindMessageSenderChat) {
		if ([TGFlattenDictOf(sender)[@"chat_id"] isKindOfClass:NSNumber.class])
			senderChatId = TGFlattenDictOf(sender)[@"chat_id"];
	} else if ([TGFlattenDictOf(sender)[@"user_id"] isKindOfClass:NSNumber.class]) {
		senderId = TGFlattenDictOf(sender)[@"user_id"];
	}

	NSDictionary *sendingState = [TGFlattenDictOf(m)[@"sending_state"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"sending_state"]
		: nil;
	NSString *sendingStateType = [TGFlattenDictOf(sendingState)[@"@type"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(sendingState)[@"@type"]
		: @"";
	TDMessageSendingStateKind sendingKind = TDMessageSendingStateKindForTypeName(sendingStateType);
	NSString *sendingStatus = @"sent";
	switch (sendingKind) {
		case TDMessageSendingStateKindMessageSendingStatePending:
			sendingStatus = @"pending";
			break;
		case TDMessageSendingStateKindMessageSendingStateFailed:
			sendingStatus = @"failed";
			break;
		case TDMessageSendingStateKindUnknown:
			break;
	}
	BOOL canRetry = sendingKind == TDMessageSendingStateKindMessageSendingStateFailed &&
		TGFlattenBool(TGFlattenDictOf(sendingState)[@"can_retry"]);
	BOOL needAnotherReplyQuote = sendingKind == TDMessageSendingStateKindMessageSendingStateFailed &&
		TGFlattenBool(TGFlattenDictOf(sendingState)[@"need_another_reply_quote"]);
	BOOL needDropReply = sendingKind == TDMessageSendingStateKindMessageSendingStateFailed &&
		TGFlattenBool(TGFlattenDictOf(sendingState)[@"need_drop_reply"]);
	int64_t requiredPaidMessageStarCount = sendingKind == TDMessageSendingStateKindMessageSendingStateFailed
		? TGFlattenLongLong(TGFlattenDictOf(sendingState)[@"required_paid_message_star_count"])
		: 0;

	return @{
		@"id" : TGFlattenDictOf(m)[@"id"] ?: @0,
		@"text" : text,
		@"kind" : ctype,
		@"date" : TGFlattenDictOf(m)[@"date"] ?: @0,
		@"outgoing" : TGFlattenDictOf(m)[@"is_outgoing"] ?: @NO,
		@"senderId" : senderId,
		@"senderChatId" : senderChatId,
		@"sendingState" : sendingStatus,
		@"canRetry" : @(canRetry),
		@"needAnotherReplyQuote" : @(needAnotherReplyQuote),
		@"needDropReply" : @(needDropReply),
		@"requiredPaidMessageStarCount" : @(requiredPaidMessageStarCount),
		@"sendErrorMessage" : TGSendFailureMessage(sendingState, NO) ?: @"",
	};
}

NSString *TGQuickReplyContentLabel(NSString *kind) {
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGL(@"Message.Photo", @"Photo");
		case TDMessageContentKindMessageVideo:
			return TGL(@"Message.Video", @"Video");
		case TDMessageContentKindMessageAnimation:
			return TGL(@"Message.Animation", @"GIF");
		case TDMessageContentKindMessageSticker:
			return TGL(@"Message.Sticker", @"Sticker");
		case TDMessageContentKindMessageVoiceNote:
			return TGL(@"Message.Audio", @"Voice message");
		case TDMessageContentKindMessageVideoNote:
			return TGL(@"Message.VideoMessage", @"Video Message");
		case TDMessageContentKindMessageDocument:
			return TGL(@"Message.File", @"File");
		case TDMessageContentKindMessageAudio:
			return TGL(@"SharedMedia.CategoryOther", @"Audio");
		case TDMessageContentKindMessageContact:
			return TGL(@"Message.Contact", @"Contact");
		case TDMessageContentKindMessagePoll:
			return TGL(@"Watch.Message.Poll", @"Poll");
		case TDMessageContentKindMessageLocation:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageRichMessage:
			return TGL(@"Attachment.Article", @"Article");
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
	return TGFlattenLength(kind) ? TGL(@"Watch.Message.Unsupported", @"Unsupported Message") : @"";
}

NSDictionary *TGQuickReplyShortcutFromUpdate(NSDictionary *shortcut) {
	if (![shortcut isKindOfClass:NSDictionary.class])
		return nil;
	NSNumber *shortcutId = TGFlattenDictOf(shortcut)[@"id"];
	if (![shortcutId isKindOfClass:NSNumber.class])
		return nil;

	NSDictionary *brief = TGMsgBrief(TGFlattenDictOf(shortcut)[@"first_message"]);
	NSString *preview = TGFlattenDictOf(brief)[@"text"];
	if (!TGFlattenLength(preview))
		preview = TGQuickReplyContentLabel(TGFlattenDictOf(brief)[@"kind"] ?: @"");

	return @{
		@"id" : shortcutId,
		@"name" : [TGFlattenDictOf(shortcut)[@"name"] isKindOfClass:NSString.class]
			? TGFlattenDictOf(shortcut)[@"name"]
			: @"",
		@"messageCount" : TGFlattenDictOf(shortcut)[@"message_count"] ?: @0,
		@"preview" : preview ?: @"",
	};
}

NSArray *TGCustomEmojiRunsFromEntities(NSArray *entities, NSString *text) {
	NSMutableArray *runs = [NSMutableArray array];
	for (NSDictionary *entity in TGFlattenCollectionOf(entities)) {
		if (![entity isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *type = TGFlattenDictOf(entity)[@"type"];
		if (TDTextEntityTypeKindForTypeName(TGFlattenDictOf(type)[@"@type"]) != TDTextEntityTypeKindTextEntityTypeCustomEmoji)
			continue;
		NSRange range = NSMakeRange((NSUInteger)TGFlattenInteger(TGFlattenDictOf(entity)[@"offset"]),
			(NSUInteger)TGFlattenInteger(TGFlattenDictOf(entity)[@"length"]));
		if (NSMaxRange(range) > TGFlattenLength(text))
			continue;
		long long customEmojiId = TGFlattenLongLong(TGFlattenDictOf(type)[@"custom_emoji_id"]);
		if (!customEmojiId)
			continue;
		[runs addObject:@{
			@"range" : [NSValue valueWithRange:range],
			@"glyph" : [text substringWithRange:range],
			@"customEmojiId" : @(customEmojiId),
		}];
	}
	return runs;
}

NSArray *TGMentionNameRunsFromEntities(NSArray *entities, NSString *text) {
	NSMutableArray *runs = [NSMutableArray array];
	for (NSDictionary *entity in TGFlattenCollectionOf(entities)) {
		if (![entity isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *type = TGFlattenDictOf(entity)[@"type"];
		if (TDTextEntityTypeKindForTypeName(TGFlattenDictOf(type)[@"@type"]) != TDTextEntityTypeKindTextEntityTypeMentionName)
			continue;
		NSRange range = NSMakeRange((NSUInteger)TGFlattenInteger(TGFlattenDictOf(entity)[@"offset"]),
			(NSUInteger)TGFlattenInteger(TGFlattenDictOf(entity)[@"length"]));
		if (NSMaxRange(range) > TGFlattenLength(text))
			continue;
		int64_t userId = TGFlattenLongLong(TGFlattenDictOf(type)[@"user_id"]);
		if (!userId)
			continue;
		[runs addObject:@{
			@"range" : [NSValue valueWithRange:range],
			@"text" : [text substringWithRange:range],
			@"userId" : @(userId),
		}];
	}
	return runs;
}

static NSString *const kTGSlowModeWaitPrefix = @"SLOWMODE_WAIT_";

static NSString *TGSendFailureDurationText(NSInteger seconds) {
	seconds = MAX(seconds, (NSInteger)1);
	if (seconds < 60)
		return TGLPlural(@"MessageTimer.Seconds", seconds, @"%ld second", @"%ld seconds");
	if (seconds < 3600) {
		NSInteger minutes = (seconds + 59) / 60;
		return TGLPlural(@"MessageTimer.Minutes", minutes, @"%ld minute", @"%ld minutes");
	}
	NSInteger hours = (seconds + 3599) / 3600;
	return TGLPlural(@"MessageTimer.Hours", hours, @"%ld hour", @"%ld hours");
}

NSString *TGSendFailureMessage(NSDictionary *sendingState, BOOL slowModeActiveForChat) {
	NSDictionary *state = TGMsgDictOf(sendingState);
	if (TDMessageSendingStateKindForTypeName(TGMsgStringOf(TGFlattenDictOf(state)[@"@type"])) != TDMessageSendingStateKindMessageSendingStateFailed)
		return nil;

	NSDictionary *error = TGMsgDictOf(TGFlattenDictOf(state)[@"error"]);
	NSString *errorMessage = TGMsgStringOf(TGFlattenDictOf(error)[@"message"]);
	double retryAfter = TGFlattenDouble(TGFlattenDictOf(state)[@"retry_after"]);

	if ([errorMessage hasPrefix:kTGSlowModeWaitPrefix]) {
		NSInteger seconds = TGFlattenInteger([errorMessage substringFromIndex:TGFlattenLength(kTGSlowModeWaitPrefix)]);
		if (seconds <= 0 && retryAfter > 0)
			seconds = (NSInteger)ceil(retryAfter);
		return [NSString stringWithFormat:TGL(@"Toast.SlowModeWaitFormat", @"Slow mode is active. Try again in %@"),
			TGSendFailureDurationText(seconds)];
	}

	NSInteger requiredPaidMessageStarCount = TGFlattenInteger(TGFlattenDictOf(state)[@"required_paid_message_star_count"]);
	if (requiredPaidMessageStarCount > 0) {
		NSString *starsText = TGLPlural(@"Chat.PaidMessage.Confirm.Text.Stars", requiredPaidMessageStarCount,
			@"%@ Star", @"%@ Stars");
		return [NSString stringWithFormat:TGL(@"Chat.PaidMessage.RequiredAmount", @"This message requires %@ to send"),
			starsText];
	}

	if (retryAfter > 0) {
		NSInteger seconds = (NSInteger)ceil(retryAfter);
		if (slowModeActiveForChat) {
			return [NSString stringWithFormat:TGL(@"Toast.SlowModeWaitFormat", @"Slow mode is active. Try again in %@"),
				TGSendFailureDurationText(seconds)];
		}
		return [NSString stringWithFormat:TGL(@"Toast.PleaseWaitBeforeSendingFormat", @"Please wait %@ before sending again"),
			TGSendFailureDurationText(seconds)];
	}

	return TGFlattenLength(errorMessage) ? errorMessage : nil;
}
