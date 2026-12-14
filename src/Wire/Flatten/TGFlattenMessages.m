#import "TGFlattenMessages.h"
#import "TGDecodeFault.h"
#import "TDObject+Decode.h"
#import "TGDisappearingMedia.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGMessageModel.h"
#import "TGFlattenValues.h"
#import "TGFlattenContext.h"
#import "TGMessagesDerivation.h"
#import "TGMessagePresentation.h"
#import <math.h>

BOOL TGMsgLooksLikeMp3(NSString *mimeType, NSString *fileName) {
	if ([TGFlattenStringOf(mimeType) isEqualToString:@"audio/mpeg"] || [TGFlattenStringOf(mimeType) isEqualToString:@"audio/mp3"])
		return YES;
	return [TGFlattenStringOf(fileName.pathExtension.lowercaseString) isEqualToString:@"mp3"];
}

NSString *TGMsgNotificationSoundPath(TDMessage *message) {
	NSString *mimeType = nil;
	NSString *fileName = nil;
	int32_t duration = 0;
	TDFile *file = nil;
	if ([message.content isKindOfClass:TDMessageAudio.class]) {
		TDAudio *audio = ((TDMessageAudio *)message.content).audio;
		mimeType = audio.mimeType;
		fileName = audio.fileName;
		duration = audio.duration;
		file = audio.audio;
	} else if ([message.content isKindOfClass:TDMessageDocument.class]) {
		TDDocument *document = ((TDMessageDocument *)message.content).document;
		mimeType = document.mimeType;
		fileName = document.fileName;
		file = document.document;
	} else {
		return nil;
	}
	if (!TGMsgLooksLikeMp3(mimeType, fileName) || duration >= 60 || file.size >= 1024 * 1024 || !file.local.isDownloadingCompleted)
		return nil;
	return file.local.path.length ? file.local.path : nil;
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

BOOL TGMsgCanReactTo(TDAvailableReactions *reactions) {
	if (!reactions || reactions.unavailabilityReason)
		return NO;
	return reactions.topReactions.count || reactions.recentReactions.count || reactions.popularReactions.count;
}

NSDictionary *TGMsgBrief(NSDictionary *m) {
	if (![m isKindOfClass:NSDictionary.class])
		return nil;

	TDMessageContent *typedContent = [TDMessageContent decodeJSON:TGFlattenDictOf(m)[@"content"] source:TGDecodeSourceUpdate];

	NSString *text = @"";
	if (TGMessageDisappears(m))
		text = TGDisappearingMediaLabel(typedContent) ?: @"";
	else
		text = TGMessageContentText(typedContent).text ?: TGMessageContentCaption(typedContent).text ?: @"";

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

	TDMessage *typedMessage = [TDMessage decodeJSON:m source:TGDecodeSourceUpdate];
	return @{
		@"text" : text,
		TGMessageModelKey : typedMessage ?: (id)[NSNull null],
		@"sendingState" : sendingStatus,
		@"canRetry" : @(canRetry),
		@"needAnotherReplyQuote" : @(needAnotherReplyQuote),
		@"needDropReply" : @(needDropReply),
		@"requiredPaidMessageStarCount" : @(requiredPaidMessageStarCount),
		@"sendErrorMessage" : TGSendFailureMessage([TDMessageSendingState decodeJSON:sendingState source:TGDecodeSourceUpdate], NO) ?: @"",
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

static NSString *const TGQuickReplyEntryKey = @"quickReply";

NSArray *TGFlattenQuickReplyMessages(NSDictionary *result) {
	NSMutableArray *out = [NSMutableArray array];
	NSArray *messages = result[@"messages"];
	if (![messages isKindOfClass:NSArray.class])
		return out;
	for (NSDictionary *m in messages) {
		TDQuickReplyMessage *typed = [TDQuickReplyMessage decodeJSON:m source:TGDecodeSourceUpdate];
		if (!typed)
			continue;
		TDMessageContent *content = typed.content;
		TDMessageSendingStateFailed *failure = typed.sendingState.kind == TDMessageSendingStateKindMessageSendingStateFailed
			? (TDMessageSendingStateFailed *)typed.sendingState
			: nil;
		NSString *text = TGMediaContentDisappears(content)
			? (TGDisappearingMediaLabel(content) ?: @"")
			: (TGMessageContentText(content).text ?: TGMessageContentCaption(content).text ?: @"");
		[out addObject:@{
			@"text" : text,
			@"canBeEdited" : @(typed.canBeEdited),
			@"canRetry" : @(failure.canRetry),
			TGQuickReplyEntryKey : typed,
		}];
	}
	return out;
}

TDQuickReplyMessage *TGQuickReplyMessageOf(NSDictionary *entry) {
	id typed = [entry isKindOfClass:NSDictionary.class] ? entry[TGQuickReplyEntryKey] : nil;
	return [typed isKindOfClass:TDQuickReplyMessage.class] ? typed : nil;
}

static TDFile *TGMessageMainFile(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).video.video;
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).animation.animation;
		case TDMessageContentKindMessageDocument:
			return ((TDMessageDocument *)content).document.document;
		case TDMessageContentKindMessageVoiceNote:
			return ((TDMessageVoiceNote *)content).voiceNote.voice;
		case TDMessageContentKindMessageAudio:
			return ((TDMessageAudio *)content).audio.audio;
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageAnimatedEmoji: case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageCall: case TDMessageContentKindMessageChatAddedToCommunity: case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost:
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
		case TDMessageContentKindMessagePaymentRefunded: case TDMessageContentKindMessagePaymentSuccessful: case TDMessageContentKindMessagePaymentSuccessfulBot: case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessagePinMessage: case TDMessageContentKindMessagePoll: case TDMessageContentKindMessagePollOptionAdded: case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode: case TDMessageContentKindMessageProximityAlertTriggered: case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage: case TDMessageContentKindMessageScreenshotTaken: case TDMessageContentKindMessageStakeDice: case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageStory: case TDMessageContentKindMessageSuggestBirthdate: case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved: case TDMessageContentKindMessageSuggestedPostDeclined: case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded: case TDMessageContentKindMessageSuggestProfilePhoto: case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText: case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported: case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected: case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideoChatEnded: case TDMessageContentKindMessageVideoChatScheduled: case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageWebAppDataReceived: case TDMessageContentKindMessageWebAppDataSent:
			return nil;
	}
}

NSDictionary *TGFlattenMessage(NSDictionary *m, TGFlattenContext *context) {
	TDMessage *message = [TDMessage decodeJSON:m source:TGDecodeSourceUpdate];
	TDFile *mainFile = TGMessageMainFile(message.content);
	if (mainFile && context.rememberFileState)
		context.rememberFileState(mainFile);
	return @{TGMessageModelKey : message ?: (id)[NSNull null]};
}
