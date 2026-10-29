#import "TGFlattenMessages.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenSavedMessages.h"
#import "TGResultIsError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGMessageModel.h"
#import "TGFlattenValues.h"
#import "TGFlattenMessage.h"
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
	TDMessageContent *typedContent = [TDMessageContent objectWithJSON:content];

	NSString *text = @"";
	if (TGMessageDisappears(m)) {
		text = TGDisappearingMediaLabel(typedContent) ?: @"";
	} else {
		NSDictionary *body = [TGFlattenDictOf(content)[@"text"] isKindOfClass:NSDictionary.class]
			? TGFlattenDictOf(content)[@"text"]
			: ([TGFlattenDictOf(content)[@"caption"] isKindOfClass:NSDictionary.class]
					  ? TGFlattenDictOf(content)[@"caption"]
					  : nil);
		if ([TGFlattenDictOf(body)[@"text"] isKindOfClass:NSString.class])
			text = TGFlattenDictOf(body)[@"text"];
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

	TDMessage *typedMessage = [TDMessage objectWithJSON:m];
	return @{
		@"id" : TGFlattenDictOf(m)[@"id"] ?: @0,
		@"text" : text,
		@"kind" : typedContent.typeName ?: @"",
		@"date" : TGFlattenDictOf(m)[@"date"] ?: @0,
		@"outgoing" : TGFlattenDictOf(m)[@"is_outgoing"] ?: @NO,
		TGMessageModelKey : typedMessage ?: (id)[NSNull null],
		@"sendingState" : sendingStatus,
		@"canRetry" : @(canRetry),
		@"needAnotherReplyQuote" : @(needAnotherReplyQuote),
		@"needDropReply" : @(needDropReply),
		@"requiredPaidMessageStarCount" : @(requiredPaidMessageStarCount),
		@"sendErrorMessage" : TGSendFailureMessage(sendingState, NO) ?: @"",
	};
}

NSArray *TGCustomEmojiRunsFromEntities(NSArray<TDTextEntity *> *entities, NSString *text) {
	NSMutableArray *runs = [NSMutableArray array];
	for (TDTextEntity *entity in entities) {
		if (![entity.type isKindOfClass:TDTextEntityTypeCustomEmoji.class])
			continue;
		if (entity.offset < 0 || entity.length <= 0 || NSMaxRange(NSMakeRange(entity.offset, entity.length)) > TGFlattenLength(text))
			continue;
		NSRange range = NSMakeRange((NSUInteger)entity.offset, (NSUInteger)entity.length);
		long long customEmojiId = ((TDTextEntityTypeCustomEmoji *)entity.type).customEmojiId;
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

NSArray *TGMentionNameRunsFromEntities(NSArray<TDTextEntity *> *entities, NSString *text) {
	NSMutableArray *runs = [NSMutableArray array];
	for (TDTextEntity *entity in entities) {
		if (![entity.type isKindOfClass:TDTextEntityTypeMentionName.class])
			continue;
		if (entity.offset < 0 || entity.length <= 0 || NSMaxRange(NSMakeRange(entity.offset, entity.length)) > TGFlattenLength(text))
			continue;
		NSRange range = NSMakeRange((NSUInteger)entity.offset, (NSUInteger)entity.length);
		int64_t userId = ((TDTextEntityTypeMentionName *)entity.type).userId;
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

NSDictionary *TGMessageLinkTargetFromInfo(TDMessageLinkInfo *info) {
	return @{
		@"chatId" : @(info.chatId),
		@"messageId" : @(info.message ? info.message.identifier : 0),
		@"mediaTimestamp" : @(info.mediaTimestamp),
	};
}

BOOL TGPollVoterIsChat(TDPollVoter *voter) {
	return [voter.voterId isKindOfClass:TDMessageSenderChat.class];
}

int64_t TGPollVoterId(TDPollVoter *voter) {
	id sender = voter.voterId;
	if ([sender isKindOfClass:TDMessageSenderChat.class])
		return ((TDMessageSenderChat *)sender).chatId;
	if ([sender isKindOfClass:TDMessageSenderUser.class])
		return ((TDMessageSenderUser *)sender).userId;
	return 0;
}

NSArray *TGFlattenPublicForwards(TDPublicForwards *result) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDPublicForward *forward in result.forwards) {
		if (forward.kind != TDPublicForwardKindPublicForwardMessage)
			continue;
		TDMessage *message = ((TDPublicForwardMessage *)forward).message;
		if (!message)
			continue;
		[out addObject:@{@"chatId" : @(message.chatId),
			@"date" : @(message.date),
			@"views" : @(message.interactionInfo.viewCount)}];
	}
	return out;
}

NSArray *TGFlattenQuickReplyMessages(NSDictionary *result, TGFlattenContext *context) {
	NSMutableArray *out = [NSMutableArray array];
	NSArray *messages = result[@"messages"];
	if (![messages isKindOfClass:NSArray.class])
		return out;
	for (NSDictionary *m in messages) {
		if (![m isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *flat = TGFlattenMessage(m, context);
		if (!flat)
			continue;
		TDQuickReplyMessage *typed = [TDQuickReplyMessage objectWithJSON:m];
		NSMutableDictionary *entry = [flat mutableCopy];
		entry[@"canBeEdited"] = @(typed.canBeEdited);
		[out addObject:entry];
	}
	return out;
}
