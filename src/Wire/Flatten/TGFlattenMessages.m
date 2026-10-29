#import "TGFlattenMessages.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenSavedMessages.h"
#import "TGResultIsError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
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
	if (contentKind == TDMessageContentKindMessageAudio) {
		media = TGMsgDictOf(TGFlattenDictOf(content)[@"audio"]);
		fileKey = @"audio";
	} else if (contentKind == TDMessageContentKindMessageDocument) {
		media = TGMsgDictOf(TGFlattenDictOf(content)[@"document"]);
		fileKey = @"document";
	} else {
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

TDMessageSendOptions *TGMsgSendOptions(NSDictionary *options) {
	TDMessageSchedulingState *scheduling = nil;
	NSTimeInterval sendDate = TGFlattenDouble(TGFlattenDictOf(options)[@"sendDate"]);
	if (sendDate > 0)
		scheduling = [[TDMessageSchedulingStateSendAtDate alloc] initWithSendDate:(int32_t)sendDate repeatPeriod:0];
	else if (TGFlattenBool(TGFlattenDictOf(options)[@"whenOnline"]))
		scheduling = [[TDMessageSchedulingStateSendWhenOnline alloc] init];

	int64_t paidMessageStarCount = 0;
	int64_t paidStarCount = TGFlattenLongLong(TGFlattenDictOf(options)[@"paidStarCount"]);
	if (paidStarCount > 0) {
		NSInteger messageCount = TGFlattenInteger(TGFlattenDictOf(options)[@"paidStarMessageCount"]);
		if (messageCount < 1)
			messageCount = 1;
		paidMessageStarCount = paidStarCount * messageCount;
	}

	return [[TDMessageSendOptions alloc] initWithSuggestedPostInfo:nil
											   disableNotification:TGFlattenBool(TGFlattenDictOf(options)[@"silent"])
													fromBackground:NO
													protectContent:TGFlattenBool(TGFlattenDictOf(options)[@"protect"])
												allowPaidBroadcast:NO
											  paidMessageStarCount:paidMessageStarCount
								 updateOrderOfInstalledStickerSets:NO
												   schedulingState:scheduling
														  effectId:TGFlattenLongLong(TGFlattenDictOf(options)[@"effectId"])
														 sendingId:0
													   onlyPreview:NO];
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
	if (sendingKind == TDMessageSendingStateKindMessageSendingStatePending)
		sendingStatus = @"pending";
	else if (sendingKind == TDMessageSendingStateKindMessageSendingStateFailed)
		sendingStatus = @"failed";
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
		return TGStr_MessageTimer_Seconds(seconds);
	if (seconds < 3600) {
		NSInteger minutes = (seconds + 59) / 60;
		return TGStr_MessageTimer_Minutes(minutes);
	}
	NSInteger hours = (seconds + 3599) / 3600;
	return TGStr_MessageTimer_Hours(hours);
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
		return TGStr_Toast_SlowModeWaitFormat(TGSendFailureDurationText(seconds));
	}

	NSInteger requiredPaidMessageStarCount = TGFlattenInteger(TGFlattenDictOf(state)[@"required_paid_message_star_count"]);
	if (requiredPaidMessageStarCount > 0) {
		NSString *starsText = TGStr_Chat_PaidMessage_Confirm_Text_Stars(requiredPaidMessageStarCount);
		return TGStr_Chat_PaidMessage_RequiredAmount(starsText);
	}

	if (retryAfter > 0) {
		NSInteger seconds = (NSInteger)ceil(retryAfter);
		if (slowModeActiveForChat) {
			return TGStr_Toast_SlowModeWaitFormat(TGSendFailureDurationText(seconds));
		}
		return TGStr_Toast_PleaseWaitBeforeSendingFormat(TGSendFailureDurationText(seconds));
	}

	return TGFlattenLength(errorMessage) ? errorMessage : nil;
}
