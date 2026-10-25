#import "TGFlattenMessages.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenSavedMessages.h"
#import "TGResultIsError.h"
#import "TGLocalization.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TDMessageSendingState.h"
#import "TDTextEntityType.h"
#import <math.h>

static NSDictionary *TGMsgDictOf(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGMsgStringOf(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

BOOL TGMsgLooksLikeMp3(NSString *mimeType, NSString *fileName) {
	if ([mimeType isEqualToString:@"audio/mpeg"] || [mimeType isEqualToString:@"audio/mp3"])
		return YES;
	return [fileName.pathExtension.lowercaseString isEqualToString:@"mp3"];
}

NSString *TGMsgNotificationSoundPathFromRaw(NSDictionary *message) {
	NSDictionary *content = TGMsgDictOf(message[@"content"]);
	NSString *kind = TGMsgStringOf(content[@"@type"]);
	NSDictionary *media = nil;
	NSString *fileKey = nil;
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
	switch (contentKind) {
		case TDMessageContentKindMessageAudio: {
			media = TGMsgDictOf(content[@"audio"]);
			fileKey = @"audio";
			break;
		}
		case TDMessageContentKindMessageDocument: {
			media = TGMsgDictOf(content[@"document"]);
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

	NSString *mimeType = TGMsgStringOf(media[@"mime_type"]);
	NSString *fileName = TGMsgStringOf(media[@"file_name"]);
	if (!TGMsgLooksLikeMp3(mimeType, fileName))
		return nil;
	if ([media[@"duration"] doubleValue] >= 60)
		return nil;

	NSDictionary *file = TGMsgDictOf(media[fileKey]);
	if ([file[@"size"] longLongValue] >= 1024 * 1024)
		return nil;
	NSDictionary *local = TGMsgDictOf(file[@"local"]);
	if (![local[@"is_downloading_completed"] boolValue])
		return nil;
	NSString *path = TGMsgStringOf(local[@"path"]);
	return path.length ? path : nil;
}

NSDictionary *TGMsgSendOptions(NSDictionary *options) {
	NSMutableDictionary *out = [@{
		@"@type" : @"messageSendOptions",
		@"disable_notification" : @([options[@"silent"] boolValue]),
		@"protect_content" : @([options[@"protect"] boolValue]),
		@"from_background" : @NO,
	} mutableCopy];

	NSTimeInterval sendDate = [options[@"sendDate"] doubleValue];
	if (sendDate > 0)
		out[@"scheduling_state"] = @{@"@type" : @"messageSchedulingStateSendAtDate",
			@"send_date" : @((int32_t)sendDate)};
	else if ([options[@"whenOnline"] boolValue])
		out[@"scheduling_state"] = @{@"@type" : @"messageSchedulingStateSendWhenOnline"};

	int64_t effectId = [options[@"effectId"] longLongValue];
	if (effectId)
		out[@"effect_id"] = @(effectId);

	int64_t paidStarCount = [options[@"paidStarCount"] longLongValue];
	if (paidStarCount > 0) {
		NSInteger messageCount = [options[@"paidStarMessageCount"] integerValue];
		if (messageCount < 1)
			messageCount = 1;
		out[@"paid_message_star_count"] = @(paidStarCount * messageCount);
	}

	return out;
}

BOOL TGMsgCanReactTo(NSDictionary *reactions) {
	if (TGResultIsError(reactions))
		return NO;
	if ([reactions[@"unavailability_reason"] isKindOfClass:NSDictionary.class])
		return NO;
	for (NSString *key in @[ @"top_reactions", @"recent_reactions", @"popular_reactions" ]) {
		NSArray *list = reactions[key];
		if ([list isKindOfClass:NSArray.class] && list.count)
			return YES;
	}
	return NO;
}

NSDictionary *TGMsgBrief(NSDictionary *m) {
	if (![m isKindOfClass:NSDictionary.class])
		return nil;

	NSDictionary *content = [m[@"content"] isKindOfClass:NSDictionary.class]
		? m[@"content"]
		: @{};
	NSString *ctype = [content[@"@type"] isKindOfClass:NSString.class]
		? content[@"@type"]
		: @"";

	NSString *text = @"";
	if (TGMessageDisappears(m)) {
		text = TGDisappearingMediaLabel(ctype) ?: @"";
	} else {
		NSDictionary *body = [content[@"text"] isKindOfClass:NSDictionary.class]
			? content[@"text"]
			: ([content[@"caption"] isKindOfClass:NSDictionary.class]
					  ? content[@"caption"]
					  : nil);
		if ([body[@"text"] isKindOfClass:NSString.class])
			text = body[@"text"];
	}

	NSNumber *senderId = @0;
	NSNumber *senderChatId = @0;
	NSDictionary *sender = [m[@"sender_id"] isKindOfClass:NSDictionary.class]
		? m[@"sender_id"]
		: nil;
	if (TDMessageSenderKindForTypeName(sender[@"@type"]) == TDMessageSenderKindMessageSenderChat) {
		if ([sender[@"chat_id"] isKindOfClass:NSNumber.class])
			senderChatId = sender[@"chat_id"];
	} else if ([sender[@"user_id"] isKindOfClass:NSNumber.class]) {
		senderId = sender[@"user_id"];
	}

	NSDictionary *sendingState = [m[@"sending_state"] isKindOfClass:NSDictionary.class]
		? m[@"sending_state"]
		: nil;
	NSString *sendingStateType = [sendingState[@"@type"] isKindOfClass:NSString.class]
		? sendingState[@"@type"]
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
		[sendingState[@"can_retry"] boolValue];
	BOOL needAnotherReplyQuote = sendingKind == TDMessageSendingStateKindMessageSendingStateFailed &&
		[sendingState[@"need_another_reply_quote"] boolValue];
	BOOL needDropReply = sendingKind == TDMessageSendingStateKindMessageSendingStateFailed &&
		[sendingState[@"need_drop_reply"] boolValue];
	int64_t requiredPaidMessageStarCount = sendingKind == TDMessageSendingStateKindMessageSendingStateFailed
		? [sendingState[@"required_paid_message_star_count"] longLongValue]
		: 0;

	return @{
		@"id" : m[@"id"] ?: @0,
		@"text" : text,
		@"kind" : ctype,
		@"date" : m[@"date"] ?: @0,
		@"outgoing" : m[@"is_outgoing"] ?: @NO,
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
	return kind.length ? TGL(@"Watch.Message.Unsupported", @"Unsupported Message") : @"";
}

NSDictionary *TGQuickReplyShortcutFromUpdate(NSDictionary *shortcut) {
	if (![shortcut isKindOfClass:NSDictionary.class])
		return nil;
	NSNumber *shortcutId = shortcut[@"id"];
	if (![shortcutId isKindOfClass:NSNumber.class])
		return nil;

	NSDictionary *brief = TGMsgBrief(shortcut[@"first_message"]);
	NSString *preview = brief[@"text"];
	if (!preview.length)
		preview = TGQuickReplyContentLabel(brief[@"kind"] ?: @"");

	return @{
		@"id" : shortcutId,
		@"name" : [shortcut[@"name"] isKindOfClass:NSString.class]
			? shortcut[@"name"]
			: @"",
		@"messageCount" : shortcut[@"message_count"] ?: @0,
		@"preview" : preview ?: @"",
	};
}

NSArray *TGCustomEmojiRunsFromEntities(NSArray *entities, NSString *text) {
	NSMutableArray *runs = [NSMutableArray array];
	for (NSDictionary *entity in entities) {
		if (![entity isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *type = entity[@"type"];
		if (TDTextEntityTypeKindForTypeName(type[@"@type"]) != TDTextEntityTypeKindTextEntityTypeCustomEmoji)
			continue;
		NSRange range = NSMakeRange((NSUInteger)[entity[@"offset"] integerValue],
			(NSUInteger)[entity[@"length"] integerValue]);
		if (NSMaxRange(range) > text.length)
			continue;
		long long customEmojiId = [type[@"custom_emoji_id"] longLongValue];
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
	for (NSDictionary *entity in entities) {
		if (![entity isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *type = entity[@"type"];
		if (TDTextEntityTypeKindForTypeName(type[@"@type"]) != TDTextEntityTypeKindTextEntityTypeMentionName)
			continue;
		NSRange range = NSMakeRange((NSUInteger)[entity[@"offset"] integerValue],
			(NSUInteger)[entity[@"length"] integerValue]);
		if (NSMaxRange(range) > text.length)
			continue;
		int64_t userId = [type[@"user_id"] longLongValue];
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
	if (TDMessageSendingStateKindForTypeName(TGMsgStringOf(state[@"@type"])) != TDMessageSendingStateKindMessageSendingStateFailed)
		return nil;

	NSDictionary *error = TGMsgDictOf(state[@"error"]);
	NSString *errorMessage = TGMsgStringOf(error[@"message"]);
	double retryAfter = [state[@"retry_after"] doubleValue];

	if ([errorMessage hasPrefix:kTGSlowModeWaitPrefix]) {
		NSInteger seconds = [[errorMessage substringFromIndex:kTGSlowModeWaitPrefix.length] integerValue];
		if (seconds <= 0 && retryAfter > 0)
			seconds = (NSInteger)ceil(retryAfter);
		return [NSString stringWithFormat:TGL(@"Toast.SlowModeWaitFormat", @"Slow mode is active. Try again in %@"),
			TGSendFailureDurationText(seconds)];
	}

	NSInteger requiredPaidMessageStarCount = [state[@"required_paid_message_star_count"] integerValue];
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

	return errorMessage.length ? errorMessage : nil;
}
