#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGDurationText.h"
#import "TGDateUtils.h"
#import "TGTDLibInt64.h"
#import "TGServiceSharedLine.h"
#import "TGMediaPreviewName.h"
#import "TGBase64.h"
#import "TGClient+MessageContent.h"
#import "TGFlattenMessages.h"
#import "TGFlattenPayments.h"
#import "TGFlattenTranslation.h"
#import "TGLocalization.h"
#import "TDMessageContent.h"
#import "TDPassportElementType.h"
#import "TDStickerFormat.h"
#import "TDCallDiscardReason.h"
#import "TDDiceStickers.h"
#import "TDMessageSender.h"
#import "TDSuggestedPostRefundReason.h"
#import "TDPollType.h"
#import "TDPaidMedia.h"
#import "TDMessageOrigin.h"
#import "TDMessageReplyTo.h"
#import "TDMessageSendingState.h"
#import "TDMessageSelfDestructType.h"
#import "TDSuggestedPostPrice.h"
#import "TDSuggestedPostState.h"
#import "TGFlattenValues.h"

@implementation TGFlattenContext
@end

NSData *TGCliBase64(id value) {
	return TGBase64Decode(value);
}

NSTimeInterval TGDestructDeadlineFromRemaining(NSTimeInterval remainingSeconds, NSTimeInterval now) {
	return remainingSeconds > 0 ? now + remainingSeconds : 0;
}

NSTimeInterval TGRemainingSecondsUntilDestruct(NSTimeInterval deadline, NSTimeInterval now) {
	if (deadline <= 0)
		return 0;
	NSTimeInterval remaining = deadline - now;
	return remaining > 0 ? remaining : 0;
}

BOOL TGMessageIsScheduled(NSDictionary *message) {
	return [TGFlattenDictOf(message)[@"scheduling_state"] isKindOfClass:NSDictionary.class];
}

static NSArray *TGPhotoSizeList(NSArray *sizes) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:[TGFlattenCollectionOf(sizes) count]];
	for (NSDictionary *size in TGFlattenCollectionOf(sizes)) {
		NSNumber *fileId = TGFlattenDictOf(TGFlattenDictOf(size)[@"photo"])[@"id"];
		NSNumber *width = TGFlattenDictOf(size)[@"width"];
		NSNumber *height = TGFlattenDictOf(size)[@"height"];
		if (![fileId isKindOfClass:NSNumber.class] || TGFlattenLongLong(fileId) == 0)
			continue;
		if (TGFlattenIntValue(width) < 1 || TGFlattenIntValue(height) < 1)
			continue;
		[out addObject:@{@"id" : fileId, @"w" : width, @"h" : height}];
	}
	[out sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
		int wa = TGFlattenIntValue(TGFlattenDictOf(a)[@"w"]), wb = TGFlattenIntValue(TGFlattenDictOf(b)[@"w"]);
		if (wa == wb)
			return NSOrderedSame;
		return wa < wb ? NSOrderedAscending : NSOrderedDescending;
	}];
	return out;
}

static NSString *TGDocumentExtension(NSString *fileName, NSString *mimeType) {
	NSString *extension = [fileName pathExtension];
	if (!TGFlattenLength(extension) && [mimeType isKindOfClass:NSString.class]) {
		NSRange slash = [mimeType rangeOfString:@"/" options:NSBackwardsSearch];
		if (slash.location != NSNotFound)
			extension = [mimeType substringFromIndex:slash.location + 1];
	}
	if (TGFlattenLength(extension) > 4)
		extension = TGSafeSubstringToIndex(extension, 4);
	return extension.uppercaseString ?: @"";
}

static NSString *TGUnsupportedMessageTextValue(void) {
	return TGStr_Conversation_UnsupportedMediaPlaceholder();
}

static BOOL TGDrawableMessageKind(NSString *ctype) {
	if (!TGFlattenLength(ctype))
		return NO;
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageUnsupported:
			return YES;
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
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
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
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
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageManagedBotCreated:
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
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return NO;
}

static NSString *TGServiceTitleForChat(TGFlattenContext *context, int64_t chatId) {
	if (!chatId)
		return nil;
	id title = TGFlattenDictOf(context.chatsById[@(chatId)])[@"title"];
	return ([title isKindOfClass:NSString.class] && [title length]) ? title : nil;
}

static NSString *TGServiceUserName(TGFlattenContext *context, int64_t userId) {
	if (!userId)
		return TGStr_Premium_GiftedTitle_Someone();
	NSString *name = context.userName ? context.userName(userId) : nil;
	if (TGFlattenLength(name))
		return name;
	name = TGServiceTitleForChat(context, userId);
	return TGFlattenLength(name) ? name : TGStr_Premium_GiftedTitle_Someone();
}

static int64_t TGServiceSenderId(id sender) {
	if (![sender isKindOfClass:NSDictionary.class])
		return 0;
	int64_t user = TGTDLibInt64(TGFlattenDictOf(((NSDictionary *)sender))[@"user_id"]);
	if (user)
		return user;
	return TGTDLibInt64(TGFlattenDictOf(((NSDictionary *)sender))[@"chat_id"]);
}

static NSString *TGServiceSenderName(TGFlattenContext *context, id sender) {
	return TGServiceUserName(context, TGServiceSenderId(sender));
}

static NSString *TGServiceUserList(TGFlattenContext *context, id userIds) {
	if (![userIds isKindOfClass:NSArray.class])
		return TGStr_Notification_UnknownUserListLowercase();
	NSMutableArray *names = [NSMutableArray array];
	for (NSNumber *uid in TGFlattenCollectionOf(userIds))
		if ([uid isKindOfClass:NSNumber.class])
			[names addObject:TGServiceUserName(context, TGFlattenLongLong(uid))];
	return [TGFlattenCollectionOf(names) count] ? [names componentsJoinedByString:@", "]
					   : TGStr_Notification_UnknownUserListLowercase();
}

static NSString *TGServiceCountedWord(NSInteger count, NSString *singular) {
	if ([TGFlattenStringOf(singular) isEqualToString:@"second"])
		return TGStr_MessageTimer_Seconds(count);
	if ([TGFlattenStringOf(singular) isEqualToString:@"minute"])
		return TGStr_MessageTimer_Minutes(count);
	if ([TGFlattenStringOf(singular) isEqualToString:@"hour"])
		return TGStr_MessageTimer_Hours(count);
	if ([TGFlattenStringOf(singular) isEqualToString:@"day"])
		return TGStr_MessageTimer_Days(count);
	if ([TGFlattenStringOf(singular) isEqualToString:@"week"])
		return TGStr_MessageTimer_Weeks(count);
	if ([TGFlattenStringOf(singular) isEqualToString:@"month"])
		return TGStr_MessageTimer_Months(count);
	if ([TGFlattenStringOf(singular) isEqualToString:@"task"])
		return TGStr_Notification_TodoTasks(count);
	if ([TGFlattenStringOf(singular) isEqualToString:@"winner"])
		return TGStr_Notification_GiveawayWinnersCount(count);
	return TGStr_Notification_PaidMessage_Messages(count);
}

static NSString *TGServiceTimeWords(NSInteger seconds) {
	if (seconds < 1)
		return TGServiceCountedWord(0, @"second");
	if (seconds < 60)
		return TGServiceCountedWord(seconds, @"second");
	if (seconds < 3600)
		return TGServiceCountedWord(seconds / 60, @"minute");
	if (seconds < 86400)
		return TGServiceCountedWord(seconds / 3600, @"hour");
	if (seconds < 7 * 86400)
		return TGServiceCountedWord(seconds / 86400, @"day");
	if (seconds < 31 * 86400)
		return TGServiceCountedWord(seconds / (7 * 86400), @"week");
	return TGServiceCountedWord(seconds / (30 * 86400), @"month");
}

static NSString *TGServiceClockLength(NSInteger seconds) {
	return TGDurationText(seconds);
}

static NSString *TGServiceStars(long long count) {
	return TGStr_Notification_StarsCount((NSInteger)count);
}

static NSString *TGServiceAmount(id currency, long long amount) {
	NSString *code = [currency isKindOfClass:NSString.class] ? currency : @"";
	if ([TGFlattenStringOf(code) isEqualToString:@"XTR"])
		return TGServiceStars(amount);
	if (!TGFlattenLength(code))
		return TGPayDecimalAmount(amount, code);
	return [NSString stringWithFormat:@"%@ %@", TGPayDecimalAmount(amount, code), code];
}

static NSString *TGServiceDateWords(NSTimeInterval stamp) {
	if (stamp < 1)
		return TGStr_Notification_DateLater();
	return [TGDateUtils stringForDateAndTime:(int)stamp];
}

static NSString *TGServicePremiumLength(NSDictionary *content) {
	NSInteger months = TGFlattenInteger(TGFlattenDictOf(content)[@"month_count"]);
	if (months > 0)
		return TGServiceCountedWord(months, @"month");
	NSInteger days = TGFlattenInteger(TGFlattenDictOf(content)[@"day_count"]);
	if (days > 0)
		return TGServiceCountedWord(days, @"day");
	return TGStr_Notification_PremiumGift_Title();
}

NSString *TGServiceCallTitle(NSDictionary *content, BOOL mine) {
	TDCallDiscardReasonKind reason = TDCallDiscardReasonKindForTypeName(TGFlattenDictOf(TGFlattenDictOf(content)[@"discard_reason"])[@"@type"]);
	BOOL video = TGFlattenBool(TGFlattenDictOf(content)[@"is_video"]);
	BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed;
	BOOL declined = reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;

	if (missed || declined)
		return mine ? (video ? TGStr_Notification_VideoCallCanceled()
							 : TGStr_Notification_CallCanceled())
					: (video ? TGStr_Notification_VideoCallMissed()
							 : TGStr_Notification_CallMissed());
	return mine ? (video ? TGStr_Notification_VideoCallOutgoing()
						 : TGStr_Notification_CallOutgoing())
				: (video ? TGStr_Notification_VideoCallIncoming()
						 : TGStr_Notification_CallIncoming());
}

static NSString *TGServiceCallLine(NSDictionary *content, BOOL mine) {
	TDCallDiscardReasonKind reason = TDCallDiscardReasonKindForTypeName(TGFlattenDictOf(TGFlattenDictOf(content)[@"discard_reason"])[@"@type"]);
	NSInteger seconds = TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]);
	BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed ||
		reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;
	NSString *title = TGServiceCallTitle(content, mine);

	if (!missed && seconds > 0)
		return TGStr_Notification_CallTimeFormat(title, TGServiceTimeWords(seconds));
	return title;
}

NSString *TGServiceGroupCallTitle(NSDictionary *content, BOOL mine) {
	if (TGFlattenBool(TGFlattenDictOf(content)[@"was_missed"]))
		return mine ? TGStr_Chat_CallMessage_DeclinedGroupCall()
					: TGStr_Chat_CallMessage_MissedGroupCall();
	return mine ? TGStr_Chat_CallMessage_OutgoingGroupCall()
				: TGStr_Chat_CallMessage_IncomingGroupCall();
}

static NSString *TGServiceGroupCallLine(NSDictionary *content, BOOL mine) {
	NSInteger seconds = TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]);
	NSString *title = TGServiceGroupCallTitle(content, mine);
	if (TGFlattenBool(TGFlattenDictOf(content)[@"is_active"]) || TGFlattenBool(TGFlattenDictOf(content)[@"was_missed"]))
		return title;
	if (seconds > 0)
		return TGStr_Notification_CallTimeFormat(title, TGServiceTimeWords(seconds));
	return title;
}

static NSString *TGServicePassportKinds(NSArray *types) {
	NSMutableArray *words = [NSMutableArray array];
	for (NSDictionary *entry in TGFlattenCollectionOf(types)) {
		NSString *kind = [entry isKindOfClass:NSDictionary.class]
			? TGFlattenDictOf(entry)[@"@type"]
			: nil;
		NSString *word = nil;
		switch (TDPassportElementTypeKindForTypeName(kind)) {
			case TDPassportElementTypeKindPassportElementTypePersonalDetails:
				word = TGStr_Notification_PassportValuePersonalDetails();
				break;
			case TDPassportElementTypeKindPassportElementTypePassport:
			case TDPassportElementTypeKindPassportElementTypeInternalPassport:
			case TDPassportElementTypeKindPassportElementTypeDriverLicense:
			case TDPassportElementTypeKindPassportElementTypeIdentityCard:
				word = TGStr_Notification_PassportValueProofOfIdentity();
				break;
			case TDPassportElementTypeKindPassportElementTypeAddress:
				word = TGStr_Notification_PassportValueAddress();
				break;
			case TDPassportElementTypeKindPassportElementTypeBankStatement:
			case TDPassportElementTypeKindPassportElementTypeUtilityBill:
			case TDPassportElementTypeKindPassportElementTypeRentalAgreement:
			case TDPassportElementTypeKindPassportElementTypePassportRegistration:
			case TDPassportElementTypeKindPassportElementTypeTemporaryRegistration:
				word = TGStr_Notification_PassportValueProofOfAddress();
				break;
			case TDPassportElementTypeKindPassportElementTypePhoneNumber:
				word = TGStr_Notification_PassportValuePhone();
				break;
			case TDPassportElementTypeKindPassportElementTypeEmailAddress:
				word = TGStr_Notification_PassportValueEmail();
				break;
			case TDPassportElementTypeKindUnknown:
				break;
		}
		if (TGFlattenLength(word) && ![words containsObject:word])
			[words addObject:word];
	}
	return [TGFlattenCollectionOf(words) count] ? [words componentsJoinedByString:@", "]
					   : TGStr_Notification_PassportValueDocuments();
}

static NSString *TGServiceTopicLine(NSDictionary *content, NSString *ctype,
	NSString *actor, BOOL named) {
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageForumTopicCreated:
			return TGStr_Notification_ForumTopicCreated();
		case TDMessageContentKindMessageForumTopicEdited: {
			NSString *name = TGFlattenDictOf(content)[@"name"];
			BOOL iconEdited = TGFlattenBool(TGFlattenDictOf(content)[@"edit_icon_custom_emoji_id"]);
			if (TGFlattenLength(name) && iconEdited)
				return named
					? TGStr_Notification_ForumTopicRenamedAndIconChangedAuthor(actor, name)
					: TGStr_Notification_ForumTopicRenamed(name);
			if (TGFlattenLength(name))
				return named
					? TGStr_Notification_ForumTopicRenamedAuthor(actor, name)
					: TGStr_Notification_ForumTopicRenamed(name);
			if (iconEdited)
				return named
					? TGStr_Notification_ForumTopicIconOnlyChangedAuthor(actor)
					: TGStr_Notification_ForumTopicIconOnlyChanged();
			return nil;
		}
		case TDMessageContentKindMessageForumTopicIsClosedToggled: {
			BOOL closed = TGFlattenBool(TGFlattenDictOf(content)[@"is_closed"]);
			if (named)
				return closed
					? TGStr_Notification_ForumTopicClosedAuthor(actor)
					: TGStr_Notification_ForumTopicReopenedAuthor(actor);
			return closed ? TGStr_Notification_ForumTopicClosed()
						  : TGStr_Notification_ForumTopicReopened();
		}
		case TDMessageContentKindMessageForumTopicIsHiddenToggled: {
			BOOL hidden = TGFlattenBool(TGFlattenDictOf(content)[@"is_hidden"]);
			if (named)
				return hidden
					? TGStr_Notification_ForumTopicHiddenAuthor(actor)
					: TGStr_Notification_ForumTopicUnhiddenAuthor(actor);
			return hidden ? TGStr_Notification_ForumTopicHidden()
						  : TGStr_Notification_ForumTopicUnhidden();
		}
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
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
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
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
			break;
	}
	return nil;
}

static NSString *TGServiceGiftLine(TGFlattenContext *context, NSDictionary *content,
	NSString *ctype, NSString *actor, BOOL mine) {
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageGiftedPremium: {
			NSString *length = TGServicePremiumLength(content);
			return mine
				? TGStr_Notification_PremiumGift_SentYou(length)
				: TGStr_Notification_PremiumGift_Sent(actor, length);
		}
		case TDMessageContentKindMessagePremiumGiftCode: {
			if (TGFlattenBool(TGFlattenDictOf(content)[@"is_from_giveaway"]))
				return TGStr_Notification_GiftLink();
			NSString *length = TGServicePremiumLength(content);
			return mine
				? TGStr_Notification_PremiumGift_SentYou(length)
				: TGStr_Notification_PremiumGift_Sent(actor, length);
		}
		case TDMessageContentKindMessageGiftedStars: {
			NSString *stars = TGServiceStars(TGFlattenLongLong(TGFlattenDictOf(content)[@"star_count"]));
			return mine
				? TGStr_Notification_StarsGift_SentYou(stars)
				: TGStr_Notification_StarsGift_Sent(actor, stars);
		}
		case TDMessageContentKindMessageGiftedGrams: {
			long long grams = TGFlattenLongLong(TGFlattenDictOf(content)[@"gram_amount"]);
			NSString *amount = [NSString stringWithFormat:@"%.2f TON", grams / 1000000000.0];
			return mine
				? TGStr_Notification_GiftedTon_SentYou(amount)
				: TGStr_Notification_GiftedTon_Sent(actor, amount);
		}
		case TDMessageContentKindMessageGiveawayPrizeStars:
			return TGStr_Notification_StarsPrize();
		case TDMessageContentKindMessageGift: {
			NSString *sender = TGServiceSenderName(context, TGFlattenDictOf(content)[@"sender_id"]);
			return mine
				? TGStr_Notification_Gift_SentYou(TGServiceSenderName(context, TGFlattenDictOf(content)[@"receiver_id"]))
				: TGStr_Notification_Gift_Sent(sender);
		}
		case TDMessageContentKindMessageUpgradedGift:
			return mine
				? TGStr_Notification_StarsGift_UpgradeSelf()
				: TGStr_Notification_StarsGift_Upgrade(actor);
		case TDMessageContentKindMessageRefundedUpgradedGift:
			return TGStr_Notification_GiftUpgradeRefunded();
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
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
		case TDMessageContentKindMessageDocument:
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
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated:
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
		case TDMessageContentKindMessageProximityAlertTriggered:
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
			break;
	}
	return nil;
}

NSString *TGPinnedDescriptorForContentKind(NSString *kind) {
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Chat_PinnedDescriptor_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Chat_PinnedDescriptor_Video();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Chat_PinnedDescriptor_VideoMessage();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Chat_PinnedDescriptor_VoiceMessage();
		case TDMessageContentKindMessageAudio:
			return TGStr_Chat_PinnedDescriptor_MusicFile();
		case TDMessageContentKindMessageDocument:
			return TGStr_Chat_PinnedDescriptor_File();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Chat_PinnedDescriptor_GIF();
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji:
			return TGStr_Chat_PinnedDescriptor_Sticker();
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageVenue:
			return TGStr_Chat_PinnedDescriptor_Map();
		case TDMessageContentKindMessageContact:
			return TGStr_Chat_PinnedDescriptor_Contact();
		case TDMessageContentKindMessageGame:
			return TGStr_Chat_PinnedDescriptor_Game();
		case TDMessageContentKindMessagePoll:
			return TGStr_Chat_PinnedDescriptor_Poll();
		case TDMessageContentKindMessageChecklist:
			return TGStr_Chat_PinnedDescriptor_Checklist();
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Chat_PinnedDescriptor_Article();
		case TDMessageContentKindUnknown:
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
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return nil;
}

NSString *TGComposePinnedNotice(NSString *actor, NSString *descriptor) {
	if (!TGFlattenLength(descriptor))
		return nil;
	return TGStr_Chat_PinnedNoticeFormat(actor, descriptor);
}

static NSDictionary *TGServiceAction(TGFlattenContext *context, NSDictionary *m,
	NSDictionary *content, NSString *ctype,
	NSString *actor, BOOL named, BOOL mine,
	BOOL isChannel, BOOL isSecretChat) {
	if (!TGFlattenLength(ctype) || TGDrawableMessageKind(ctype))
		return nil;

	NSString *line = nil;
	NSDictionary *photo = nil;
	NSNumber *pinnedId = nil;
	NSNumber *oldBackgroundMessageId = nil;
	NSNumber *onlyForSelf = nil;
	NSNumber *backgroundId = nil;

	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageSupergroupChatCreate: {
			NSString *title = TGFlattenDictOf(content)[@"title"];
			if (isChannel)
				line = TGStr_Notification_CreatedChannel();
			else if (TGFlattenLength(title) && named)
				line = TGStr_Notification_CreatedChatWithTitle(actor, title);
			else if (named)
				line = TGStr_Notification_CreatedChat(actor);
			else
				line = TGStr_Notification_CreatedGroup();
			break;
		}
		case TDMessageContentKindMessageChatChangeTitle: {
			NSString *title = TGFlattenDictOf(content)[@"title"] ?: @"";
			line = (named && !isChannel)
				? TGStr_Notification_ChangedGroupName(actor, title)
				: TGStr_Channel_MessageTitleUpdated(title);
			break;
		}
		case TDMessageContentKindMessageChatChangePhoto: {
			NSDictionary *chatPhoto = [TGFlattenDictOf(content)[@"photo"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(content)[@"photo"]
				: nil;
			BOOL animated = [TGFlattenDictOf(chatPhoto)[@"animation"] isKindOfClass:NSDictionary.class];
			if (isChannel)
				line = animated ? TGStr_Channel_MessageVideoUpdated()
								: TGStr_Channel_MessagePhotoUpdated();
			else if (named)
				line = animated
					? TGStr_Notification_ChangedGroupVideo(actor)
					: TGStr_Notification_ChangedGroupPhoto(actor);
			else
				line = animated ? TGStr_Group_MessageVideoUpdated()
								: TGStr_Group_MessagePhotoUpdated();
			photo = chatPhoto;
			break;
		}
		case TDMessageContentKindMessageChatDeletePhoto: {
			if (isChannel)
				line = TGStr_Channel_MessagePhotoRemoved();
			else if (named)
				line = TGStr_Notification_RemovedGroupPhoto(actor);
			else
				line = TGStr_Group_MessagePhotoRemoved();
			break;
		}
		case TDMessageContentKindMessageChatAddMembers: {
			NSArray *added = TGFlattenDictOf(content)[@"member_user_ids"];
			int64_t actorId = TGServiceSenderId(TGFlattenDictOf(m)[@"sender_id"]);
			if ([TGFlattenCollectionOf(added) count] == 1 && TGFlattenLongLong(added[0]) == actorId)
				line = isChannel
					? TGStr_Notification_JoinedChannel(actor)
					: TGStr_Notification_JoinedChat(actor);
			else
				line = TGStr_Notification_Invited(actor, TGServiceUserList(context, added));
			break;
		}
		case TDMessageContentKindMessageChatDeleteMember: {
			int64_t goneId = TGFlattenLongLong(TGFlattenDictOf(content)[@"user_id"]);
			int64_t actorId = TGServiceSenderId(TGFlattenDictOf(m)[@"sender_id"]);
			if (goneId == actorId)
				line = isChannel
					? TGStr_Notification_LeftChannel(actor)
					: TGStr_Notification_LeftChat(actor);
			else
				line = TGStr_Notification_Kicked(actor, TGServiceUserName(context, goneId));
			break;
		}
		case TDMessageContentKindMessageChatJoinByLink: {
			line = mine
				? TGStr_Notification_JoinedGroupByLinkYou()
				: TGStr_Notification_JoinedGroupByLink(actor);
			break;
		}
		case TDMessageContentKindMessageChatJoinByRequest: {
			if (mine)
				line = isChannel
					? TGStr_Notification_JoinedChannelByRequestYou()
					: TGStr_Notification_JoinedGroupByRequestYou();
			else
				line = TGStr_Notification_JoinedGroupByRequest(actor);
			break;
		}
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChatUpgradeFrom: {
			line = nil;
			break;
		}
		case TDMessageContentKindMessageChatOwnerLeft: {
			NSString *heir = TGServiceUserName(context,
				TGFlattenLongLong(TGFlattenDictOf(content)[@"new_owner_user_id"]));
			line = TGStr_Notification_GroupCreatorChangePending(actor, heir);
			break;
		}
		case TDMessageContentKindMessageChatOwnerChanged: {
			line = TGStr_Notification_GroupCreatorChangeApplied(actor, TGServiceUserName(context, TGFlattenLongLong(TGFlattenDictOf(content)[@"new_owner_user_id"])));
			break;
		}
		case TDMessageContentKindMessageChatHasProtectedContentToggled: {
			BOOL protectionOn = TGFlattenBool(TGFlattenDictOf(content)[@"new_has_protected_content"]);
			if (protectionOn)
				line = mine
					? TGStr_Notification_CopyProtection_EnabledYou()
					: TGStr_Notification_CopyProtection_Enabled(actor);
			else
				line = mine
					? TGStr_Notification_CopyProtection_DisabledYou()
					: TGStr_Notification_CopyProtection_Disabled(actor);
			break;
		}
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: {
			line = mine
				? TGStr_Notification_CopyProtection_RequestYou()
				: TGStr_Notification_CopyProtection_Request(actor);
			break;
		}
		case TDMessageContentKindMessageChatAddedToCommunity: {
			NSString *title = TGServiceTitleForChat(context,
				TGFlattenLongLong(TGFlattenDictOf(content)[@"community_id"]));
			if (TGFlattenLength(title)) {
				if (isChannel)
					line = TGStr_Notification_CommunityAddedChannel(title);
				else if (mine)
					line = TGStr_Notification_CommunityAddedGroupYou(title);
				else
					line = TGStr_Notification_CommunityAddedGroup(actor, title);
			}
			break;
		}
		case TDMessageContentKindMessageChatRemovedFromCommunity: {
			if (isChannel)
				line = TGStr_Notification_CommunityRemovedChannel();
			else
				line = mine
					? TGStr_Notification_CommunityRemovedGroupYou()
					: TGStr_Notification_CommunityRemovedGroup(actor);
			break;
		}
		case TDMessageContentKindMessagePinMessage: {
			line = TGStr_Message_PinnedGenericMessage(actor);
			NSNumber *target = TGFlattenDictOf(content)[@"message_id"];
			if ([target isKindOfClass:NSNumber.class] && TGFlattenLongLong(target))
				pinnedId = target;
			break;
		}
		case TDMessageContentKindMessageScreenshotTaken: {
			if (isSecretChat && context.secretServiceText)
				line = context.secretServiceText(m);
			if (!TGFlattenLength(line))
				line = mine
					? TGStr_Notification_SecretChatMessageScreenshotSelf()
					: TGStr_Notification_SecretChatMessageScreenshot(actor);
			break;
		}
		case TDMessageContentKindMessageChatSetTheme: {
			NSString *theme = TGFlattenDictOf(content)[@"theme_name"];
			if (!TGFlattenLength(theme))
				line = mine
					? TGStr_Notification_YouDisabledTheme()
					: TGStr_Notification_DisabledTheme(actor);
			else
				line = mine
					? TGStr_Notification_YouChangedTheme(theme)
					: TGStr_Notification_ChangedTheme(actor, theme);
			break;
		}
		case TDMessageContentKindMessageChatSetBackground: {
			if (isChannel)
				line = TGStr_Notification_ChannelChangedWallpaper();
			else if (mine)
				line = TGStr_Notification_YouChangedWallpaper();
			else
				line = TGStr_Notification_ChangedWallpaper(actor);
			NSNumber *oldBackground = TGFlattenDictOf(content)[@"old_background_message_id"];
			if ([oldBackground isKindOfClass:NSNumber.class] && TGFlattenLongLong(oldBackground))
				oldBackgroundMessageId = oldBackground;
			onlyForSelf = @(TGFlattenBool(TGFlattenDictOf(content)[@"only_for_self"]));
			NSDictionary *chatBackground = [TGFlattenDictOf(content)[@"background"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(content)[@"background"]
				: nil;
			NSDictionary *newBackground = [TGFlattenDictOf(chatBackground)[@"background"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(chatBackground)[@"background"]
				: nil;
			if ([TGFlattenDictOf(newBackground)[@"id"] isKindOfClass:NSNumber.class])
				backgroundId = TGFlattenDictOf(newBackground)[@"id"];
			break;
		}
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: {
			if (isSecretChat && context.secretServiceText)
				line = context.secretServiceText(m);
			NSInteger seconds = TGFlattenInteger(TGFlattenDictOf(content)[@"message_auto_delete_time"]);
			int64_t fromUser = TGFlattenLongLong(TGFlattenDictOf(content)[@"from_user_id"]);
			if (!TGFlattenLength(line) && isChannel) {
				line = seconds > 0
					? TGStr_Conversation_AutoremoveTimerSetChannel(TGServiceTimeWords(seconds))
					: TGStr_Conversation_AutoremoveTimerRemovedChannel();
			} else if (!TGFlattenLength(line) && seconds > 0) {
				line = mine
					? TGStr_Conversation_AutoremoveTimerSetUserYou(TGServiceTimeWords(seconds))
					: TGStr_Conversation_AutoremoveTimerSetUser(fromUser ? TGServiceUserName(context, fromUser) : actor, TGServiceTimeWords(seconds));
			} else if (!TGFlattenLength(line)) {
				line = mine
					? TGStr_Conversation_AutoremoveTimerRemovedUserYou()
					: TGStr_Conversation_AutoremoveTimerRemovedUser(fromUser ? TGServiceUserName(context, fromUser) : actor);
			}
			break;
		}
		case TDMessageContentKindMessageChatBoost: {
			NSInteger boosts = TGFlattenInteger(TGFlattenDictOf(content)[@"boost_count"]);
			if (boosts > 1) {
				NSString *timesStr = TGStr_Notification_Boost_Times(boosts);
				line = mine
					? TGStr_Notification_Boost_MultipleYou(timesStr)
					: TGStr_Notification_Boost_Multiple(actor, timesStr);
			} else
				line = mine
					? TGStr_Notification_Boost_SingleYou()
					: TGStr_Notification_Boost_Single(actor);
			break;
		}
		case TDMessageContentKindMessageVideoChatStarted: {
			line = isChannel
				? TGStr_Notification_LiveStreamStarted()
				: (named
						  ? TGStr_Notification_VoiceChatStarted(actor)
						  : TGStr_Notification_VoiceChatStartedChannel());
			break;
		}
		case TDMessageContentKindMessageVideoChatEnded: {
			NSString *length = TGServiceClockLength(
				TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]));
			if (isChannel)
				line = TGStr_Notification_LiveStreamEnded(length);
			else if (named)
				line = TGStr_Notification_VoiceChatEndedGroup(actor, length);
			else
				line = TGStr_Notification_VoiceChatEnded(length);
			break;
		}
		case TDMessageContentKindMessageVideoChatScheduled: {
			NSString *when = TGServiceDateWords(
				TGFlattenDouble(TGFlattenDictOf(content)[@"start_date"]));
			if (isChannel)
				line = TGStr_Notification_LiveStreamScheduled(when);
			else if (named)
				line = TGStr_Notification_VoiceChatScheduled(actor, when);
			else
				line = TGStr_Notification_VoiceChatScheduledChannel(when);
			break;
		}
		case TDMessageContentKindMessageInviteVideoChatParticipants: {
			NSArray *invited = TGFlattenDictOf(content)[@"user_ids"];
			BOOL invitedMe = NO;
			for (NSNumber *uid in TGFlattenCollectionOf(invited))
				if (TGFlattenLongLong(uid) == context.myUserId)
					invitedMe = YES;
			line = invitedMe
				? TGStr_Notification_VoiceChatInvitationForYou(actor)
				: TGStr_Notification_VoiceChatInvitation(actor, TGServiceUserList(context, invited));
			break;
		}
		case TDMessageContentKindMessageContactRegistered: {
			line = TGStr_Notification_Joined(actor);
			break;
		}
		case TDMessageContentKindMessageCustomServiceAction: {
			line = TGFlattenDictOf(content)[@"text"];
			break;
		}
		case TDMessageContentKindMessageGameScore: {
			NSInteger score = TGFlattenInteger(TGFlattenDictOf(content)[@"score"]);
			line = mine
				? TGStr_Notification_GameScoreYou((long)score)
				: TGStr_Notification_GameScore(actor, (long)score);
			break;
		}
		case TDMessageContentKindMessageManagedBotCreated: {
			line = TGStr_Notification_ManagedBotCreated(TGServiceUserName(context, TGFlattenLongLong(TGFlattenDictOf(content)[@"bot_user_id"])));
			break;
		}
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot: {
			NSString *amount = TGServiceAmount(TGFlattenDictOf(content)[@"currency"],
				TGFlattenLongLong(TGFlattenDictOf(content)[@"total_amount"]));
			NSString *who = contentKind == TDMessageContentKindMessagePaymentSuccessful
				? (TGServiceTitleForChat(context, TGFlattenLongLong(TGFlattenDictOf(content)[@"invoice_chat_id"]))
						  ?: actor)
				: actor;
			line = TGStr_Notification_PaymentSentNoTitle(amount, who);
			break;
		}
		case TDMessageContentKindMessagePaymentRefunded: {
			line = TGStr_Notification_PaidMessageRefund(TGServiceSenderName(context, TGFlattenDictOf(content)[@"owner_id"]), TGServiceAmount(TGFlattenDictOf(content)[@"currency"],
					TGFlattenLongLong(TGFlattenDictOf(content)[@"total_amount"])));
			break;
		}
		case TDMessageContentKindMessagePaidMessagesRefunded: {
			line = TGStr_Notification_PaidMessageRefund(actor, TGServiceStars(TGFlattenLongLong(TGFlattenDictOf(content)[@"star_count"])));
			break;
		}
		case TDMessageContentKindMessagePaidMessagePriceChanged: {
			long long price = TGFlattenLongLong(TGFlattenDictOf(content)[@"paid_message_star_count"]);
			line = mine
				? TGStr_Notification_PaidMessagePriceChangedYou(TGServiceStars(price))
				: TGStr_Notification_PaidMessagePriceChanged(actor, TGServiceStars(price));
			break;
		}
		case TDMessageContentKindMessageDirectMessagePriceChanged: {
			if (!TGFlattenBool(TGFlattenDictOf(content)[@"is_enabled"]))
				line = TGStr_Notification_ChannelMessageDisabled(actor);
			else {
				long long price = TGFlattenLongLong(TGFlattenDictOf(content)[@"paid_message_star_count"]);
				if (price > 0) {
					NSString *format = TGStr_Notification_ChannelMessagePriceChangedAndEnabledChannelMessage((NSInteger)price);
					line = [format stringByReplacingOccurrencesOfString:@"{name}"
										withString:actor];
				} else
					line = TGStr_Notification_ChannelMessagePriceZeroChangedAndEnabledChannelMessage(actor);
			}
			break;
		}
		case TDMessageContentKindMessageGiveawayCreated: {
			long long stars = TGFlattenLongLong(TGFlattenDictOf(content)[@"star_count"]);
			if (stars > 0)
				line = isChannel
					? TGStr_Notification_GiveawayStartedStars(actor, @(stars))
					: TGStr_Notification_GiveawayStartedStarsGroup(actor, @(stars));
			else
				line = isChannel
					? TGStr_Notification_GiveawayStarted(actor)
					: TGStr_Notification_GiveawayStartedGroup(actor);
			break;
		}
		case TDMessageContentKindMessageGiveawayCompleted: {
			NSInteger winners = TGFlattenInteger(TGFlattenDictOf(content)[@"winner_count"]);
			NSInteger unclaimed = TGFlattenInteger(TGFlattenDictOf(content)[@"unclaimed_prize_count"]);
			if (winners < 1)
				line = TGStr_Notification_GiveawayCompletedNoWinners();
			else if (unclaimed > 0)
				line = TGStr_Notification_GiveawayCompletedPartial(TGServiceCountedWord(winners, @"winner"), (long)unclaimed);
			else
				line = TGStr_Notification_GiveawayCompletedAllClaimed(TGServiceCountedWord(winners, @"winner"));
			break;
		}
		case TDMessageContentKindMessageProximityAlertTriggered: {
			NSInteger metres = TGFlattenInteger(TGFlattenDictOf(content)[@"distance"]);
			NSString *span = metres >= 1000
				? [NSString stringWithFormat:@"%.1f km", metres / 1000.0]
				: [NSString stringWithFormat:@"%ld m", (long)metres];
			line = TGStr_Notification_ProximityReached(TGServiceSenderName(context, TGFlattenDictOf(content)[@"traveler_id"]), span, TGServiceSenderName(context, TGFlattenDictOf(content)[@"watcher_id"]));
			break;
		}
		case TDMessageContentKindMessageSuggestProfilePhoto: {
			line = TGStr_Notification_SuggestedProfilePhoto();
			photo = [TGFlattenDictOf(content)[@"photo"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(content)[@"photo"]
				: nil;
			break;
		}
		case TDMessageContentKindMessageSuggestBirthdate: {
			line = TGStr_Notification_SuggestBirthdate();
			break;
		}
		case TDMessageContentKindMessagePassportDataSent: {
			NSString *recipient = TGServiceTitleForChat(context,
				TGFlattenLongLong(TGFlattenDictOf(m)[@"chat_id"])) ?: actor;
			line = TGStr_Notification_PassportValuesSentMessage(recipient, TGServicePassportKinds(TGFlattenDictOf(content)[@"types"]));
			break;
		}
		case TDMessageContentKindMessagePassportDataReceived: {
			line = nil;
			break;
		}
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted: {
			NSString *option = TGFlattenDictOf(TGFlattenDictOf(content)[@"text"])[@"text"] ?: TGFlattenDictOf(content)[@"text"];
			BOOL added = contentKind == TDMessageContentKindMessagePollOptionAdded;
			if ([option isKindOfClass:NSString.class] && [option length])
				line = added
					? TGStr_Notification_PollAddedOption(actor, option)
					: TGStr_Notification_PollDeletedOption(actor, option);
			break;
		}
		case TDMessageContentKindMessageChecklistTasksDone: {
			NSInteger done = [TGFlattenCollectionOf(TGFlattenDictOf(content)[@"marked_as_done_task_ids"]) count];
			NSInteger undone = [TGFlattenCollectionOf(TGFlattenDictOf(content)[@"marked_as_not_done_task_ids"]) count];
			if (done)
				line = TGStr_Notification_TodoMultipleCompleted(actor, TGServiceCountedWord(done, @"task"));
			else if (undone)
				line = TGStr_Notification_TodoMultipleIncompleted(actor, TGServiceCountedWord(undone, @"task"));
			break;
		}
		case TDMessageContentKindMessageChecklistTasksAdded: {
			line = TGStr_Notification_ChecklistTasksAdded(actor, TGServiceCountedWord([TGFlattenCollectionOf(TGFlattenDictOf(content)[@"tasks"]) count], @"task"));
			break;
		}
		case TDMessageContentKindMessageSuggestedPostApproved: {
			line = mine ? TGStr_Chat_PostApproval_Status_UserApproved()
						: TGStr_Chat_PostApproval_Status_AdminApproved();
			break;
		}
		case TDMessageContentKindMessageSuggestedPostDeclined: {
			NSString *declineComment = [TGFlattenDictOf(content)[@"comment"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(content)[@"comment"]
				: @"";
			NSString *declineBase = mine ? TGStr_Chat_PostApproval_Status_UserRejected()
										  : TGStr_Chat_PostApproval_Status_AdminRejected();
			line = TGFlattenLength(declineComment)
				? [NSString stringWithFormat:@"%@\n%@", declineBase, declineComment]
				: declineBase;
			break;
		}
		case TDMessageContentKindMessageSuggestedPostApprovalFailed: {
			NSDictionary *failedPrice = [TGFlattenDictOf(content)[@"price"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(content)[@"price"]
				: nil;
			NSString *failedPriceType = [TGFlattenDictOf(failedPrice)[@"@type"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(failedPrice)[@"@type"]
				: @"";
			NSString *failedAmount = TDSuggestedPostPriceKindForTypeName(failedPriceType) == TDSuggestedPostPriceKindSuggestedPostPriceStar
				? TGServiceStars(TGFlattenLongLong(TGFlattenDictOf(failedPrice)[@"star_count"]))
				: [NSString stringWithFormat:@"%.2f TON",
					TGFlattenDouble(TGFlattenDictOf(failedPrice)[@"gram_cent_count"]) / 100.0];
			line = mine
				? TGStr_Chat_PostApproval_DetailStatus_UserApprovalFailed(failedAmount)
				: TGStr_Chat_PostApproval_DetailStatus_AdminApprovalFailed(failedAmount);
			break;
		}
		case TDMessageContentKindMessageSuggestedPostPaid: {
			NSString *channelName = TGServiceTitleForChat(context, TGFlattenLongLong(TGFlattenDictOf(m)[@"chat_id"]))
				?: TGStr_ChatList_UnnamedChat();
			long long stars = TGPayStars(TGFlattenDictOf(content)[@"star_amount"]);
			NSString *amount = stars > 0
				? TGServiceStars(stars)
				: [NSString stringWithFormat:@"%.2f TON", TGFlattenLongLong(TGFlattenDictOf(content)[@"gram_amount"]) / 1000000000.0];
			line = TGStr_Chat_PostApproval_DetailStatus_PostedPaid(channelName, amount);
			break;
		}
		case TDMessageContentKindMessageSuggestedPostRefunded: {
			NSString *reason = TGFlattenStringOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"@type"]);
			if (TDSuggestedPostRefundReasonKindForTypeName(reason) == TDSuggestedPostRefundReasonKindSuggestedPostRefundReasonPostDeleted)
				line = TGStr_Chat_PostApproval_DetailStatus_FailedDeleted();
			else
				line = TGStr_Chat_PostApproval_DetailStatus_PaymentRefunded();
			break;
		}
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}

	if (!TGFlattenLength(line))
		line = TGServiceSharedLine(content, ctype, isChannel ? nil : actor);
	if (!TGFlattenLength(line))
		line = TGServiceTopicLine(content, ctype, actor, named);
	if (!TGFlattenLength(line))
		line = TGServiceGiftLine(context, content, ctype, actor, mine);
	if (!TGFlattenLength(line))
		line = context.botServiceText ? context.botServiceText(m) : nil;
	if (!TGFlattenLength(line))
		return nil;

	NSMutableDictionary *out = [NSMutableDictionary dictionaryWithCapacity:3];
	out[@"line"] = line;
	if (photo)
		out[@"photo"] = photo;
	if (pinnedId)
		out[@"pinnedId"] = pinnedId;
	if (oldBackgroundMessageId)
		out[@"oldBackgroundMessageId"] = oldBackgroundMessageId;
	if (onlyForSelf)
		out[@"onlyForSelf"] = onlyForSelf;
	if (backgroundId)
		out[@"backgroundId"] = backgroundId;
	return out;
}

static NSArray *TGReactionChips(TGFlattenContext *context, NSDictionary *m) {
	int64_t chatId = TGFlattenLongLong(TGFlattenDictOf(m)[@"chat_id"]);
	return context.reactionChips ? context.reactionChips(TGFlattenDictOf(TGFlattenDictOf(m)[@"interaction_info"]), chatId) : @[];
}

static NSDictionary *TGCommentInfo(NSDictionary *m) {
	NSDictionary *interaction = TGFlattenDictOf(m)[@"interaction_info"];
	NSDictionary *replyInfo = [interaction isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(interaction)[@"reply_info"]
		: nil;
	if (![replyInfo isKindOfClass:NSDictionary.class])
		return nil;

	NSInteger count = TGFlattenInteger(TGFlattenDictOf(replyInfo)[@"reply_count"]);

	NSMutableArray *repliers = [NSMutableArray array];
	for (NSDictionary *sender in TGFlattenCollectionOf(TGFlattenDictOf(replyInfo)[@"recent_replier_ids"])) {
		if (![sender isKindOfClass:NSDictionary.class])
			continue;
		if (TDMessageSenderKindForTypeName(TGFlattenDictOf(sender)[@"@type"]) != TDMessageSenderKindMessageSenderUser)
			continue;
		[repliers addObject:TGFlattenDictOf(sender)[@"user_id"] ?: @0];
	}

	return @{
		@"count" : @(count),
		@"lastMessageId" : TGFlattenDictOf(replyInfo)[@"last_message_id"] ?: @0,
		@"replierIds" : repliers,
	};
}

static NSString *TGEntityKindName(id typeName) {
	NSString *name = [typeName isKindOfClass:NSString.class] ? typeName : @"";
	return [name hasPrefix:@"textEntityType"] ? [name substringFromIndex:14] : name;
}

NSArray *TGFlattenEntities(id raw) {
	if (![raw isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray *out = [NSMutableArray array];
	for (id item in TGFlattenCollectionOf(raw)) {
		if (![item isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *entity = item;
		NSDictionary *type = [TGFlattenDictOf(entity)[@"type"] isKindOfClass:NSDictionary.class]
			? TGFlattenDictOf(entity)[@"type"]
			: nil;
		NSString *kind = TGEntityKindName(TGFlattenDictOf(type)[@"@type"]);
		if (!TGFlattenLength(kind))
			continue;
		[out addObject:@{
			@"kind" : kind,
			@"offset" : TGFlattenDictOf(entity)[@"offset"] ?: @0,
			@"length" : TGFlattenDictOf(entity)[@"length"] ?: @0,
			@"url" : [TGFlattenDictOf(type)[@"url"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(type)[@"url"]
				: @"",
			@"userId" : TGFlattenDictOf(type)[@"user_id"] ?: @0,
			@"language" : [TGFlattenDictOf(type)[@"language"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(type)[@"language"]
				: @"",
			@"timestamp" : TGFlattenDictOf(type)[@"media_timestamp"] ?: TGFlattenDictOf(type)[@"unix_time"] ?: @0,
			@"customEmojiId" : @(TGFlattenLongLong(TGFlattenDictOf(type)[@"custom_emoji_id"])),
		}];
	}
	return out;
}

NSNumber *TGPollQuizCorrectOptionId(id rawCorrectOptionIds) {
	if (![rawCorrectOptionIds isKindOfClass:NSArray.class])
		return @(-1);
	NSArray *ids = rawCorrectOptionIds;
	if ([TGFlattenCollectionOf(ids) count] == 0)
		return @(-1);
	id first = ids[0];
	return [first isKindOfClass:NSNumber.class] ? first : @(-1);
}

NSDictionary *TGFlattenPollFields(NSDictionary *poll, NSDictionary *content) {
	if (![poll isKindOfClass:NSDictionary.class])
		return @{};

	NSArray *rawOptions = [TGFlattenDictOf(poll)[@"options"] isKindOfClass:NSArray.class] ? TGFlattenDictOf(poll)[@"options"] : @[];
	NSMutableArray *options = [NSMutableArray arrayWithCapacity:[TGFlattenCollectionOf(rawOptions) count]];
	for (NSDictionary *option in TGFlattenCollectionOf(rawOptions)) {
		if (![option isKindOfClass:NSDictionary.class])
			continue;
		id optionText = TGFlattenDictOf(option)[@"text"];
		if ([optionText isKindOfClass:NSDictionary.class])
			optionText = @{@"text" : TGFlattenDictOf(optionText)[@"text"] ?: @""};
		[options addObject:@{
			@"id" : TGFlattenDictOf(option)[@"id"] ?: @"",
			@"text" : optionText ?: @"",
			@"vote_percentage" : TGFlattenDictOf(option)[@"vote_percentage"] ?: @0,
			@"voter_count" : TGFlattenDictOf(option)[@"voter_count"] ?: @0,
			@"is_chosen" : TGFlattenDictOf(option)[@"is_chosen"] ?: @NO,
		}];
	}

	NSDictionary *pollType = [TGFlattenDictOf(poll)[@"type"] isKindOfClass:NSDictionary.class] ? TGFlattenDictOf(poll)[@"type"] : nil;
	BOOL isQuiz = TDPollTypeKindForTypeName(TGFlattenDictOf(pollType)[@"@type"]) == TDPollTypeKindPollTypeQuiz;
	NSNumber *correctOptionId = isQuiz
		? TGPollQuizCorrectOptionId(TGFlattenDictOf(pollType)[@"correct_option_ids"])
		: @(-1);
	id explanation = TGFlattenDictOf(pollType)[@"explanation"];
	NSString *explanationText = [explanation isKindOfClass:NSDictionary.class]
		? (TGFlattenDictOf(explanation)[@"text"] ?: @"")
		: @"";
	NSArray *explanationEntities = [explanation isKindOfClass:NSDictionary.class]
		? TGFlattenEntities(TGFlattenDictOf(explanation)[@"entities"])
		: @[];

	id pollQuestionText = TGFlattenDictOf(TGFlattenDictOf(poll)[@"question"])[@"text"] ?: TGFlattenDictOf(poll)[@"question"];
	id pollQuestion = pollQuestionText ?: TGStr_Watch_Message_Poll();

	return @{
		@"pollId" : @(TGTDLibInt64(TGFlattenDictOf(poll)[@"id"])),
		@"pollOptions" : options,
		@"pollQuestion" : pollQuestion,
		@"pollTotal" : TGFlattenDictOf(poll)[@"total_voter_count"] ?: @0,
		@"pollClosed" : TGFlattenDictOf(poll)[@"is_closed"] ?: @NO,
		@"pollAnonymous" : TGFlattenDictOf(poll)[@"is_anonymous"] ?: @YES,
		@"pollCanGetVoters" : TGFlattenDictOf(poll)[@"can_get_voters"] ?: @NO,
		@"pollCanAddOption" : TGFlattenDictOf(content)[@"can_add_option"] ?: @NO,
		@"pollIsQuiz" : @(isQuiz),
		@"pollAllowsMultipleAnswers" : TGFlattenDictOf(poll)[@"allows_multiple_answers"] ?: @NO,
		@"pollAllowsRevoting" : TGFlattenDictOf(poll)[@"allows_revoting"] ?: @NO,
		@"pollCorrectOptionId" : correctOptionId,
		@"pollExplanation" : explanationText,
		@"pollExplanationEntities" : explanationEntities,
	};
}

NSString *TGMessageContentKindLabel(NSDictionary *content) {
	NSString *kind = [TGFlattenDictOf(content)[@"@type"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(content)[@"@type"]
		: @"";
	if (TGMediaContentDisappears(content)) {
		NSString *disappearing = TGDisappearingMediaLabel(kind);
		if (disappearing)
			return disappearing;
	}
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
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
			NSDictionary *poll = TGFlattenDictOf(content)[@"poll"];
			id questionText = TGFlattenDictOf(TGFlattenDictOf(poll)[@"question"])[@"text"] ?: TGFlattenDictOf(poll)[@"question"];
			return [questionText isKindOfClass:NSString.class] && [questionText length]
				? questionText
				: TGStr_Watch_Message_Poll();
		}
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageVenue:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageChecklist:
			return TGStr_Attachment_Todo();
		case TDMessageContentKindMessageCall:
			return TGServiceCallTitle(content, NO);
		case TDMessageContentKindMessageGroupCall:
			return TGServiceGroupCallTitle(content, NO);
		case TDMessageContentKindMessageStory:
			return TGStr_Message_Story();
		case TDMessageContentKindMessageGame:
			return TGStr_Message_Game();
		case TDMessageContentKindMessageInvoice: {
			id productTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"product_info"])[@"title"] ?: TGFlattenDictOf(content)[@"title"];
			return [productTitle isKindOfClass:NSString.class] && [productTitle length]
				? productTitle
				: TGStr_Watch_Message_Invoice();
		}
		case TDMessageContentKindMessageDice:
			return TGFlattenDictOf(content)[@"emoji"] ?: TGStr_Message_Dice();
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
			return TGMediaPreviewName(content) ?: TGStr_Message_File();
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji: {
			NSString *emoji = contentKind == TDMessageContentKindMessageSticker
				? TGFlattenDictOf(TGFlattenDictOf(content)[@"sticker"])[@"emoji"]
				: TGFlattenDictOf(content)[@"emoji"];
			if ([emoji isKindOfClass:NSString.class] && TGFlattenLength(emoji))
				return TGStr_Message_StickerText(emoji);
			return TGStr_Message_Sticker();
		}
		case TDMessageContentKindMessagePaidMedia:
			return TGStr_Message_PaidMedia();
		case TDMessageContentKindMessageUnsupported:
			return TGUnsupportedMessageTextValue();
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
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
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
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
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageManagedBotCreated:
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
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return nil;
}

NSString *TGMessageKindLabel(NSString *kind) {
	if (![kind isKindOfClass:NSString.class] || !TGFlattenLength(kind))
		return nil;
	return TGMessageContentKindLabel(@{@"@type" : kind});
}

static NSString *TGReplyOriginName(TGFlattenContext *context, NSDictionary *origin) {
	NSString *kind = [TGFlattenDictOf(origin)[@"@type"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(origin)[@"@type"]
		: @"";
	switch (TDMessageOriginKindForTypeName(kind)) {
		case TDMessageOriginKindMessageOriginUser:
			return context.userName
				? context.userName(TGFlattenLongLong(TGFlattenDictOf(origin)[@"sender_user_id"]))
				: nil;
		case TDMessageOriginKindMessageOriginHiddenUser:
			return [TGFlattenDictOf(origin)[@"sender_name"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(origin)[@"sender_name"]
				: nil;
		case TDMessageOriginKindMessageOriginChannel:
		case TDMessageOriginKindMessageOriginChat: {
			NSString *signature = TGFlattenDictOf(origin)[@"author_signature"];
			return [signature isKindOfClass:NSString.class] && TGFlattenLength(signature)
				? signature
				: nil;
		}
		case TDMessageOriginKindUnknown:
			break;
	}
	return nil;
}

static NSString *TGRichBlockPlainText(NSDictionary *block) {
	NSString *text = TGFlattenDictOf(block)[@"text"];
	if ([text isKindOfClass:NSString.class] && TGFlattenLength(text))
		return text;
	NSArray *nested = TGFlattenDictOf(block)[@"blocks"];
	if (![nested isKindOfClass:NSArray.class])
		return @"";
	NSMutableString *joined = [NSMutableString string];
	for (NSDictionary *inner in TGFlattenCollectionOf(nested)) {
		if (![inner isKindOfClass:NSDictionary.class])
			continue;
		NSString *innerText = TGRichBlockPlainText(inner);
		if (TGFlattenLength(innerText)) {
			if (TGFlattenLength(joined))
				[joined appendString:@" "];
			[joined appendString:innerText];
		}
	}
	return joined;
}

static NSDictionary *TGRichMessageSummary(NSArray *blocks) {
	NSString *kicker = nil, *title = nil, *subtitle = nil;
	NSMutableString *snippet = [NSMutableString string];
	NSNumber *coverFileId = nil, *coverW = nil, *coverH = nil;

	for (NSDictionary *block in TGFlattenCollectionOf(blocks)) {
		if (![block isKindOfClass:NSDictionary.class])
			continue;
		NSString *kind = TGFlattenDictOf(block)[@"kind"];

		if (!coverFileId && ([TGFlattenStringOf(kind) isEqualToString:@"photo"] || [TGFlattenStringOf(kind) isEqualToString:@"cover"])) {
			NSNumber *fileId = TGFlattenDictOf(block)[@"photoFileId"];
			if ([fileId isKindOfClass:NSNumber.class] && TGFlattenLongLong(fileId) != 0) {
				coverFileId = fileId;
				coverW = TGFlattenDictOf(block)[@"width"];
				coverH = TGFlattenDictOf(block)[@"height"];
			}
			for (NSDictionary *nested in TGFlattenCollectionOf(TGFlattenDictOf(block)[@"blocks"])) {
				NSNumber *nestedFileId = TGFlattenDictOf(nested)[@"photoFileId"];
				if (!coverFileId && [nestedFileId isKindOfClass:NSNumber.class] &&
					TGFlattenLongLong(nestedFileId) != 0) {
					coverFileId = nestedFileId;
					coverW = TGFlattenDictOf(nested)[@"width"];
					coverH = TGFlattenDictOf(nested)[@"height"];
				}
			}
			continue;
		}
		if (![kicker length] && [TGFlattenStringOf(kind) isEqualToString:@"kicker"]) {
			kicker = TGRichBlockPlainText(block);
			continue;
		}
		if (![title length] && [TGFlattenStringOf(kind) isEqualToString:@"title"]) {
			title = TGRichBlockPlainText(block);
			continue;
		}
		if (![subtitle length] && [TGFlattenStringOf(kind) isEqualToString:@"subtitle"]) {
			subtitle = TGRichBlockPlainText(block);
			continue;
		}
		if (TGFlattenLength(snippet) < 240 &&
			([TGFlattenStringOf(kind) isEqualToString:@"paragraph"] || [TGFlattenStringOf(kind) isEqualToString:@"header"] ||
				[TGFlattenStringOf(kind) isEqualToString:@"subheader"] || [TGFlattenStringOf(kind) isEqualToString:@"blockQuote"] ||
				[TGFlattenStringOf(kind) isEqualToString:@"pullQuote"] || [TGFlattenStringOf(kind) isEqualToString:@"footer"])) {
			NSString *text = TGRichBlockPlainText(block);
			if (TGFlattenLength(text)) {
				if (TGFlattenLength(snippet))
					[snippet appendString:@"  "];
				[snippet appendString:text];
			}
		}
	}

	return @{
		@"kicker" : kicker ?: @"",
		@"title" : title ?: @"",
		@"subtitle" : subtitle ?: @"",
		@"snippet" : snippet,
		@"coverFileId" : coverFileId ?: (id)[NSNull null],
		@"coverW" : coverW ?: (id)[NSNull null],
		@"coverH" : coverH ?: (id)[NSNull null],
	};
}

NSString *TGMessagePreview(NSDictionary *message, TGFlattenContext *context) {
	NSDictionary *content = TGFlattenDictOf(message)[@"content"];
	NSString *ctype = TGFlattenStringOf(TGFlattenDictOf(content)[@"@type"]);

	NSDictionary *previewRestrictionInfo = [TGFlattenDictOf(message)[@"restriction_info"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(message)[@"restriction_info"]
		: nil;
	NSString *previewRestrictionReason = [TGFlattenDictOf(previewRestrictionInfo)[@"restriction_reason"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(previewRestrictionInfo)[@"restriction_reason"]
		: @"";
	if (TGFlattenLength(previewRestrictionReason))
		return previewRestrictionReason;

	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageText:
			return TGFlattenDictOf(TGFlattenDictOf(content)[@"text"])[@"text"] ?: @"";
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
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
		case TDMessageContentKindMessageDocument:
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
			break;
	}

	NSString *disappearingLabel = TGMediaContentDisappears(content)
		? TGDisappearingMediaLabel(ctype)
		: nil;
	if (disappearingLabel)
		return disappearingLabel;

	NSString *caption = TGFlattenDictOf(TGFlattenDictOf(content)[@"caption"])[@"text"];
	if ([caption isKindOfClass:NSString.class] && TGFlattenLength(caption))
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
			NSString *name = TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"file_name"];
			return ([name isKindOfClass:NSString.class] && TGFlattenLength(name))
				? name
				: TGStr_Message_File();
		}
		case TDMessageContentKindMessageAudio: {
			NSString *title = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"title"];
			return ([title isKindOfClass:NSString.class] && TGFlattenLength(title))
				? title
				: TGStr_SharedMedia_CategoryOther();
		}
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessagePaidMedia:
			return TGStr_Message_PaidMedia();
		case TDMessageContentKindMessageUnsupported:
			return TGUnsupportedMessageTextValue();
		case TDMessageContentKindMessageAnimatedEmoji:
			return TGFlattenDictOf(content)[@"emoji"] ?: TGStr_Message_Emoji();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessageVenue:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageCall:
			return TGServiceCallLine(content, TGFlattenBool(TGFlattenDictOf(message)[@"is_outgoing"]));
		case TDMessageContentKindMessageGroupCall:
			return TGServiceGroupCallLine(content, TGFlattenBool(TGFlattenDictOf(message)[@"is_outgoing"]));
		case TDMessageContentKindMessagePoll: {
			NSDictionary *poll = TGFlattenDictOf(content)[@"poll"];
			id questionText = TGFlattenDictOf(TGFlattenDictOf(poll)[@"question"])[@"text"] ?: TGFlattenDictOf(poll)[@"question"];
			return [questionText isKindOfClass:NSString.class] && [questionText length]
				? questionText
				: TGStr_Watch_Message_Poll();
		}
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Attachment_Article();
		case TDMessageContentKindMessageDice: {
			NSString *emoji = TGFlattenDictOf(content)[@"emoji"];
			return [emoji isKindOfClass:NSString.class] && TGFlattenLength(emoji)
				? emoji
				: TGStr_Message_Dice();
		}
		case TDMessageContentKindMessageGame: {
			NSString *title = TGFlattenDictOf(TGFlattenDictOf(content)[@"game"])[@"title"];
			return [title isKindOfClass:NSString.class] && TGFlattenLength(title)
				? title
				: TGStr_Message_Game();
		}
		case TDMessageContentKindMessageInvoice: {
			id productTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"product_info"])[@"title"] ?: TGFlattenDictOf(content)[@"title"];
			return [productTitle isKindOfClass:NSString.class] && [productTitle length]
				? productTitle
				: TGStr_Watch_Message_Invoice();
		}
		case TDMessageContentKindMessageStory:
			return TGStr_Message_Story();
		case TDMessageContentKindMessageChecklist: {
			NSString *title = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"list"])[@"title"])[@"text"];
			return [title isKindOfClass:NSString.class] && TGFlattenLength(title)
				? title
				: TGStr_Attachment_Todo();
		}
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageExpiredVideoNote:
			return [[TGClient shared] placeholderTextForContentKind:ctype];
		case TDMessageContentKindUnknown:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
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
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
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
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageManagedBotCreated:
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
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
			break;
	}

	int64_t previewActorId = TGServiceSenderId(TGFlattenDictOf(message)[@"sender_id"]);
	NSString *previewActor = previewActorId
		? (context.userName ? context.userName(previewActorId) : nil)
		: nil;
	if (!TGFlattenLength(previewActor))
		previewActor = TGServiceTitleForChat(context, previewActorId);
	NSDictionary *previewChat = context.chatsById[TGFlattenDictOf(message)[@"chat_id"]];
	NSDictionary *action = TGServiceAction(context, message, content, ctype,
		TGFlattenLength(previewActor) ? previewActor : TGStr_Premium_GiftedTitle_Someone(),
		TGFlattenLength(previewActor) > 0, TGFlattenBool(TGFlattenDictOf(message)[@"is_outgoing"]),
		TGFlattenBool(TGFlattenDictOf(previewChat)[@"isChannel"]), TGFlattenBool(TGFlattenDictOf(previewChat)[@"isSecretChat"]));
	if (TGFlattenDictOf(action)[@"line"])
		return TGFlattenDictOf(action)[@"line"];

	return TGFlattenLength(ctype) ? TGUnsupportedMessageTextValue() : @"";
}

NSDictionary *TGFlattenMessage(NSDictionary *m, TGFlattenContext *context) {
	NSDictionary *content = TGFlattenDictOf(m)[@"content"];
	NSString *ctype = TGFlattenStringOf(TGFlattenDictOf(content)[@"@type"]);
	NSDictionary *restrictionInfo = [TGFlattenDictOf(m)[@"restriction_info"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"restriction_info"]
		: nil;
	NSString *restrictionReason = [TGFlattenDictOf(restrictionInfo)[@"restriction_reason"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(restrictionInfo)[@"restriction_reason"]
		: @"";
	NSDictionary *mainFile = nil;
	NSString *docMime = nil;
	BOOL supportsStreaming = NO;
	NSDictionary *contactInfo = nil;
	NSString *venueTitle = nil, *venueAddress = nil;
	NSInteger livePeriod = 0, liveExpiresIn = 0, liveHeading = 0;
	NSTimeInterval liveExpiresAt = 0;
	NSNumber *photoFileId = nil;
	NSNumber *docFileId = nil;
	NSString *docName = nil;
	NSString *extra = nil;
	NSNumber *latitude = nil, *longitude = nil;
	NSNumber *duration = nil;
	NSData *waveform = nil;
	NSDictionary *transcript = nil;
	BOOL isService = NO;
	BOOL invoicePaid = NO;
	NSNumber *invoiceReceiptMessageId = @0;
	BOOL paidMediaUnlocked = NO;
	NSNumber *paidMediaStarCount = @0;
	BOOL serviceNamesAuthor = NO;
	NSString *callState = nil;
	NSString *callTitle = nil;
	NSInteger callSeconds = 0;
	BOOL isVideoCall = NO;
	NSString *audioTitle = nil, *audioPerformer = nil;
	NSNumber *albumCoverId = nil;
	NSNumber *audioSize = nil;
	BOOL audioIsLocal = NO;
	NSNumber *photoW = nil, *photoH = nil;
	NSArray *photoSizes = nil;
	NSDictionary *minithumb = nil;
	int64_t stickerSetId = 0;
	NSArray *richBlocks = nil;
	NSString *richKicker = nil, *richTitle = nil, *richSubtitle = nil, *richSnippet = nil;
	NSNumber *richCoverFileId = nil, *richCoverW = nil, *richCoverH = nil;
	BOOL richIsFull = YES, richIsRtl = NO;

	int64_t actorId = TGServiceSenderId(TGFlattenDictOf(m)[@"sender_id"]);
	NSString *knownActor = actorId
		? (context.userName ? context.userName(actorId) : nil)
		: nil;
	if (!TGFlattenLength(knownActor))
		knownActor = TGServiceTitleForChat(context, actorId);
	BOOL namedActor = TGFlattenLength(knownActor) > 0;
	NSString *actorName = namedActor ? knownActor : @"Someone";

	NSDictionary *chatInfo = context.chatsById[TGFlattenDictOf(m)[@"chat_id"]];
	BOOL isChannelChat = TGFlattenBool(TGFlattenDictOf(chatInfo)[@"isChannel"]);
	BOOL isSecretChat = TGFlattenBool(TGFlattenDictOf(chatInfo)[@"isSecretChat"]);
	NSNumber *pinnedTargetId = nil;
	NSNumber *oldBackgroundMessageIdTarget = nil;
	NSNumber *onlyForSelfTarget = nil;
	NSNumber *backgroundIdTarget = nil;

	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	NSDictionary *serviceAction = TGServiceAction(context, m, content, ctype, actorName,
		namedActor, TGFlattenBool(TGFlattenDictOf(m)[@"is_outgoing"]), isChannelChat, isSecretChat);

	if (serviceAction) {
		extra = TGFlattenDictOf(serviceAction)[@"line"];
		isService = YES;
		serviceNamesAuthor = YES;
		pinnedTargetId = TGFlattenDictOf(serviceAction)[@"pinnedId"];
		oldBackgroundMessageIdTarget = TGFlattenDictOf(serviceAction)[@"oldBackgroundMessageId"];
		onlyForSelfTarget = TGFlattenDictOf(serviceAction)[@"onlyForSelf"];
		backgroundIdTarget = TGFlattenDictOf(serviceAction)[@"backgroundId"];

		NSDictionary *servicePhoto = TGFlattenDictOf(serviceAction)[@"photo"];
		NSArray *serviceSizes = TGFlattenDictOf(servicePhoto)[@"sizes"];
		if ([serviceSizes isKindOfClass:NSArray.class] && [TGFlattenCollectionOf(serviceSizes) count]) {
			photoFileId = TGFlattenDictOf(TGFlattenDictOf([serviceSizes lastObject])[@"photo"])[@"id"];
			photoW = TGFlattenDictOf([serviceSizes lastObject])[@"width"];
			photoH = TGFlattenDictOf([serviceSizes lastObject])[@"height"];
			photoSizes = TGPhotoSizeList(serviceSizes);
			minithumb = TGFlattenDictOf(servicePhoto)[@"minithumbnail"];
		}

	} else {
		switch (contentKind) {
			case TDMessageContentKindMessagePhoto: {
				NSArray *sizes = TGFlattenDictOf(TGFlattenDictOf(content)[@"photo"])[@"sizes"];
				if ([TGFlattenCollectionOf(sizes) count]) {
					photoFileId = TGFlattenDictOf(TGFlattenDictOf([sizes lastObject])[@"photo"])[@"id"];
					photoW = TGFlattenDictOf([sizes lastObject])[@"width"];
					photoH = TGFlattenDictOf([sizes lastObject])[@"height"];
					photoSizes = TGPhotoSizeList(sizes);
				}
				minithumb = TGFlattenDictOf(TGFlattenDictOf(content)[@"photo"])[@"minithumbnail"];
				break;
			}
			case TDMessageContentKindMessageVideo: {
				photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"thumbnail"])[@"file"])[@"id"];
				docFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"video"])[@"id"];
				docName = TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"file_name"];
				photoW = TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"width"];
				photoH = TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"height"];
				duration = TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"duration"];
				minithumb = TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"minithumbnail"];
				mainFile = TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"video"];
				docMime = TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"mime_type"];
				supportsStreaming = TGFlattenBool(TGFlattenDictOf(TGFlattenDictOf(content)[@"video"])[@"supports_streaming"]);
				break;
			}
			case TDMessageContentKindMessageVideoNote: {
				photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"video_note"])[@"thumbnail"])[@"file"])[@"id"];
				docFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"video_note"])[@"video"])[@"id"];
				duration = TGFlattenDictOf(TGFlattenDictOf(content)[@"video_note"])[@"duration"];
				minithumb = TGFlattenDictOf(TGFlattenDictOf(content)[@"video_note"])[@"minithumbnail"];
				transcript = TGTrTranscript(TGFlattenDictOf(TGFlattenDictOf(content)[@"video_note"])[@"speech_recognition_result"]);
				break;
			}
			case TDMessageContentKindMessageAnimation: {
				photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"thumbnail"])[@"file"])[@"id"];
				docFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"animation"])[@"id"];
				docName = TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"file_name"];
				photoW = TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"width"];
				photoH = TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"height"];
				minithumb = TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"minithumbnail"];
				duration = TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"duration"];
				mainFile = TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"animation"];
				docMime = TGFlattenDictOf(TGFlattenDictOf(content)[@"animation"])[@"mime_type"];
				break;
			}
			case TDMessageContentKindMessageSticker:
			case TDMessageContentKindMessageAnimatedEmoji: {
				NSDictionary *sticker = contentKind == TDMessageContentKindMessageSticker
					? TGFlattenDictOf(content)[@"sticker"]
					: TGFlattenDictOf(TGFlattenDictOf(content)[@"animated_emoji"])[@"sticker"];
				NSString *format = TGFlattenStringOf(TGFlattenDictOf(TGFlattenDictOf(sticker)[@"format"])[@"@type"]);

				switch (TDStickerFormatKindForTypeName(format)) {
					case TDStickerFormatKindStickerFormatTgs: {
						docFileId = TGFlattenDictOf(TGFlattenDictOf(sticker)[@"sticker"])[@"id"];
						photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(sticker)[@"thumbnail"])[@"file"])[@"id"];
						docName = @"tgs";
						break;
					}
					case TDStickerFormatKindStickerFormatWebp:
						photoFileId = TGFlattenDictOf(TGFlattenDictOf(sticker)[@"sticker"])[@"id"];
						break;
					case TDStickerFormatKindStickerFormatWebm: {
						docFileId = TGFlattenDictOf(TGFlattenDictOf(sticker)[@"sticker"])[@"id"];
						photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(sticker)[@"thumbnail"])[@"file"])[@"id"];
						docName = @"webm";
						break;
					}
					case TDStickerFormatKindUnknown:
						photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(sticker)[@"thumbnail"])[@"file"])[@"id"];
						break;
				}

				photoW = TGFlattenDictOf(sticker)[@"width"];
				photoH = TGFlattenDictOf(sticker)[@"height"];
				stickerSetId = TGFlattenLongLong(TGFlattenDictOf(sticker)[@"set_id"]);

				extra = TGFlattenDictOf(content)[@"emoji"] ?: TGFlattenDictOf(sticker)[@"emoji"];
				break;
			}
			case TDMessageContentKindMessageDocument: {
				photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"thumbnail"])[@"file"])[@"id"];
				docFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"document"])[@"id"];
				docName = TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"file_name"];
				mainFile = TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"document"];
				docMime = TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"mime_type"];
				minithumb = TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"minithumbnail"];
				extra = TGFlattenLength(docName) ? docName : @"Document";
				break;
			}
			case TDMessageContentKindMessageVoiceNote: {
				docFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"voice_note"])[@"voice"])[@"id"];
				mainFile = TGFlattenDictOf(TGFlattenDictOf(content)[@"voice_note"])[@"voice"];
				duration = TGFlattenDictOf(TGFlattenDictOf(content)[@"voice_note"])[@"duration"];

				waveform = TGCliBase64(TGFlattenDictOf(TGFlattenDictOf(content)[@"voice_note"])[@"waveform"]);
				transcript = TGTrTranscript(TGFlattenDictOf(TGFlattenDictOf(content)[@"voice_note"])[@"speech_recognition_result"]);
				extra = @"";
				break;
			}
			case TDMessageContentKindMessageAudio: {
				docFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"audio"])[@"id"];
				docName = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"file_name"];
				mainFile = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"audio"];
				docMime = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"mime_type"];
				albumCoverId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"album_cover_thumbnail"])[@"file"])[@"id"];
				if (![albumCoverId isKindOfClass:NSNumber.class])
					albumCoverId = nil;
				duration = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"duration"];
				NSNumber *rawSize = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"audio"])[@"size"];
				if (![rawSize isKindOfClass:NSNumber.class])
					rawSize = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"audio"])[@"expected_size"];
				audioSize = [rawSize isKindOfClass:NSNumber.class] ? rawSize : nil;
				audioIsLocal = TGFlattenBool(TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"audio"])[@"local"])[@"is_downloading_completed"]);
				NSString *title = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"title"];
				NSString *performer = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"performer"];
				audioTitle = [title isKindOfClass:NSString.class] ? title : nil;
				audioPerformer = [performer isKindOfClass:NSString.class] ? performer : nil;
				NSString *shownTitle = TGFlattenLength(audioTitle)
					? audioTitle
					: (TGFlattenLength(docName) ? docName.lastPathComponent
									  : TGStr_SharedMedia_CategoryOther());
				NSInteger seconds = TGFlattenInteger(duration);
				NSMutableString *lines = [NSMutableString stringWithString:shownTitle];
				if (TGFlattenLength(audioPerformer))
					[lines appendFormat:@"\n%@", audioPerformer];
				if (seconds > 0)
					[lines appendFormat:@"%@%@", TGFlattenLength(audioPerformer) ? @", " : @"\n",
						TGDurationText(seconds)];
				extra = lines;
				break;
			}
			case TDMessageContentKindMessageContact: {
				NSDictionary *c = TGFlattenDictOf(content)[@"contact"];
				NSString *name = [[NSString stringWithFormat:@"%@ %@",
					TGFlattenDictOf(c)[@"first_name"] ?: @"", TGFlattenDictOf(c)[@"last_name"] ?: @""]
					stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
				extra = [NSString stringWithFormat:@"%@\n%@", name, TGFlattenDictOf(c)[@"phone_number"] ?: @""];
				contactInfo = [c isKindOfClass:NSDictionary.class] ? c : nil;
				break;
			}
			case TDMessageContentKindMessageVenue: {
				NSDictionary *v = TGFlattenDictOf(content)[@"venue"];
				venueTitle = [TGFlattenDictOf(v)[@"title"] isKindOfClass:NSString.class] ? TGFlattenDictOf(v)[@"title"] : @"";
				venueAddress = [TGFlattenDictOf(v)[@"address"] isKindOfClass:NSString.class] ? TGFlattenDictOf(v)[@"address"] : @"";
				extra = [NSString stringWithFormat:@"%@\n%@", venueTitle, venueAddress];
				latitude = TGFlattenDictOf(TGFlattenDictOf(v)[@"location"])[@"latitude"];
				longitude = TGFlattenDictOf(TGFlattenDictOf(v)[@"location"])[@"longitude"];
				break;
			}
			case TDMessageContentKindMessageCall: {
				TDCallDiscardReasonKind reason = TDCallDiscardReasonKindForTypeName(TGFlattenDictOf(TGFlattenDictOf(content)[@"discard_reason"])[@"@type"]);
				BOOL declined = reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;
				BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed || declined;

				extra = TGServiceCallLine(content, TGFlattenBool(TGFlattenDictOf(m)[@"is_outgoing"]));
				callTitle = TGServiceCallTitle(content, TGFlattenBool(TGFlattenDictOf(m)[@"is_outgoing"]));
				callSeconds = missed ? 0 : TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]);
				callState = declined ? @"declined" : (missed ? @"missed" : @"answered");
				isVideoCall = TGFlattenBool(TGFlattenDictOf(content)[@"is_video"]);
				isService = NO;
				break;
			}
			case TDMessageContentKindMessageGroupCall: {
				extra = TGServiceGroupCallLine(content, TGFlattenBool(TGFlattenDictOf(m)[@"is_outgoing"]));
				callTitle = TGServiceGroupCallTitle(content, TGFlattenBool(TGFlattenDictOf(m)[@"is_outgoing"]));
				callSeconds = TGFlattenBool(TGFlattenDictOf(content)[@"was_missed"]) || TGFlattenBool(TGFlattenDictOf(content)[@"is_active"])
					? 0
					: TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]);
				callState = TGFlattenBool(TGFlattenDictOf(content)[@"was_missed"]) ? @"missed" : @"answered";
				isService = NO;
				break;
			}
			case TDMessageContentKindMessageDice: {
				NSDictionary *finalState = TGFlattenDictOf(content)[@"final_state"];
				NSString *finalStateType = TGFlattenStringOf(TGFlattenDictOf(finalState)[@"@type"]);
				NSDictionary *diceSticker = nil;
				switch (TDDiceStickersKindForTypeName(finalStateType)) {
					case TDDiceStickersKindDiceStickersRegular:
						diceSticker = TGFlattenDictOf(finalState)[@"sticker"];
						break;
					case TDDiceStickersKindDiceStickersSlotMachine:
						diceSticker = TGFlattenDictOf(finalState)[@"center_reel"];
						break;
					case TDDiceStickersKindUnknown:
						break;
				}
				if (diceSticker) {
					NSString *format = TGFlattenStringOf(TGFlattenDictOf(TGFlattenDictOf(diceSticker)[@"format"])[@"@type"]);
					switch (TDStickerFormatKindForTypeName(format)) {
						case TDStickerFormatKindStickerFormatTgs: {
							docFileId = TGFlattenDictOf(TGFlattenDictOf(diceSticker)[@"sticker"])[@"id"];
							photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(diceSticker)[@"thumbnail"])[@"file"])[@"id"];
							docName = @"tgs";
							break;
						}
						case TDStickerFormatKindStickerFormatWebp:
							photoFileId = TGFlattenDictOf(TGFlattenDictOf(diceSticker)[@"sticker"])[@"id"];
							break;
						case TDStickerFormatKindStickerFormatWebm: {
							docFileId = TGFlattenDictOf(TGFlattenDictOf(diceSticker)[@"sticker"])[@"id"];
							photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(diceSticker)[@"thumbnail"])[@"file"])[@"id"];
							docName = @"webm";
							break;
						}
						case TDStickerFormatKindUnknown:
							photoFileId = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(diceSticker)[@"thumbnail"])[@"file"])[@"id"];
							break;
					}
					photoW = TGFlattenDictOf(diceSticker)[@"width"];
					photoH = TGFlattenDictOf(diceSticker)[@"height"];
					stickerSetId = TGFlattenLongLong(TGFlattenDictOf(diceSticker)[@"set_id"]);
				}
				extra = [NSString stringWithFormat:@"%@  %@",
					TGFlattenDictOf(content)[@"emoji"] ?: TGStr_Message_Dice(), TGFlattenDictOf(content)[@"value"] ?: @""];
				break;
			}
			case TDMessageContentKindMessageGame: {
				extra = TGStr_Message_GameWithTitle(TGFlattenDictOf(TGFlattenDictOf(content)[@"game"])[@"title"] ?: @"");
				break;
			}
			case TDMessageContentKindMessageUnsupported: {
				extra = TGUnsupportedMessageTextValue();
				isService = NO;
				break;
			}
			case TDMessageContentKindMessageExpiredPhoto:
			case TDMessageContentKindMessageExpiredVideo:
			case TDMessageContentKindMessageExpiredVoiceNote:
			case TDMessageContentKindMessageExpiredVideoNote: {
				extra = [[TGClient shared] placeholderTextForContentKind:ctype];
				isService = NO;
				break;
			}
			case TDMessageContentKindMessagePoll: {
				NSDictionary *poll = TGFlattenDictOf(content)[@"poll"];
				id questionText = TGFlattenDictOf(TGFlattenDictOf(poll)[@"question"])[@"text"] ?: TGFlattenDictOf(poll)[@"question"];
				id question = questionText ?: TGStr_Watch_Message_Poll();
				NSMutableString *lines = [NSMutableString stringWithFormat:@"%@\n", question];
				NSInteger total = TGFlattenInteger(TGFlattenDictOf(poll)[@"total_voter_count"]);
				for (NSDictionary *option in TGFlattenCollectionOf(TGFlattenDictOf(poll)[@"options"])) {
					id rawOptionText = TGFlattenDictOf(TGFlattenDictOf(option)[@"text"])[@"text"] ?: TGFlattenDictOf(option)[@"text"];
					id optionText = rawOptionText ?: @"";
					[lines appendFormat:@"%@  %@  %ld%%\n",
						TGFlattenBool(TGFlattenDictOf(option)[@"is_chosen"]) ? @"◉" : @"○",
						optionText,
						(long)TGFlattenInteger(TGFlattenDictOf(option)[@"vote_percentage"])];
				}
				[lines appendString:TGStr_MessagePoll_VotedCount(total)];
				extra = lines;
				isService = NO;
				break;
			}
			case TDMessageContentKindMessageLocation: {
				NSDictionary *loc = TGFlattenDictOf(content)[@"location"];
				latitude = TGFlattenDictOf(loc)[@"latitude"];
				longitude = TGFlattenDictOf(loc)[@"longitude"];
				break;
			}
			case TDMessageContentKindMessageLiveLocation: {
				NSDictionary *live = TGFlattenDictOf(content)[@"location"];
				NSDictionary *loc = [TGFlattenDictOf(live)[@"location"] isKindOfClass:NSDictionary.class]
					? TGFlattenDictOf(live)[@"location"]
					: live;
				extra = TGStr_Message_LiveLocation();
				latitude = TGFlattenDictOf(loc)[@"latitude"];
				longitude = TGFlattenDictOf(loc)[@"longitude"];
				livePeriod = TGFlattenInteger(TGFlattenDictOf(live)[@"live_period"]);
				liveHeading = TGFlattenInteger(TGFlattenDictOf(live)[@"heading"]);
				liveExpiresIn = TGFlattenInteger(TGFlattenDictOf(content)[@"expires_in"]);
				liveExpiresAt = TGDestructDeadlineFromRemaining(liveExpiresIn,
					[NSDate timeIntervalSinceReferenceDate]);
				break;
			}
			case TDMessageContentKindMessageInvoice: {
				NSInteger amount = TGFlattenInteger(TGFlattenDictOf(content)[@"total_amount"]);
				NSString *currency = TGFlattenDictOf(content)[@"currency"] ?: @"";
				invoiceReceiptMessageId = TGFlattenDictOf(content)[@"receipt_message_id"] ?: @0;
				invoicePaid = TGFlattenLongLong(invoiceReceiptMessageId) != 0;
				id productTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"product_info"])[@"title"] ?: TGFlattenDictOf(content)[@"title"];
				NSString *invoiceTitle = productTitle ?: TGStr_Watch_Message_Invoice();
				NSString *amountLine = amount > 0
					? [NSString stringWithFormat:@"%.2f %@", amount / 100.0, currency]
					: nil;
				extra = TGFlattenLength(amountLine)
					? [NSString stringWithFormat:@"%@\n%@%@", invoiceTitle, amountLine,
						  invoicePaid ? TGStr_Message_InvoicePaidSuffix() : @""]
					: invoiceTitle;
				break;
			}
			case TDMessageContentKindMessageStory: {
				extra = TGStr_Message_Story();
				break;
			}
			case TDMessageContentKindMessagePaidMedia: {
				paidMediaStarCount = TGFlattenDictOf(content)[@"star_count"] ?: @0;
				NSArray *paidItems = TGFlattenDictOf(content)[@"media"];
				paidMediaUnlocked = NO;
				if ([paidItems isKindOfClass:[NSArray class]]) {
					for (NSDictionary *paidItem in TGFlattenCollectionOf(paidItems)) {
						NSString *paidType = [paidItem isKindOfClass:[NSDictionary class]]
							? TGFlattenDictOf(paidItem)[@"@type"]
							: nil;
						if (TGFlattenLength(paidType) && TDPaidMediaKindForTypeName(paidType) != TDPaidMediaKindPaidMediaPreview) {
							paidMediaUnlocked = YES;
							break;
						}
					}
				}
				extra = TGStr_Message_PaidMediaSummary(paidMediaStarCount, paidMediaUnlocked ? TGStr_Message_PaidMediaUnlockedSuffix() : @"");
				break;
			}
			case TDMessageContentKindMessageRichMessage: {
				NSDictionary *rich = [TGFlattenDictOf(content)[@"message"] isKindOfClass:NSDictionary.class]
					? TGFlattenDictOf(content)[@"message"]
					: nil;
				richBlocks = context.flattenedPageBlocks
					? context.flattenedPageBlocks(TGFlattenDictOf(rich)[@"blocks"])
					: @[];
				richIsFull = TGFlattenBool(TGFlattenDictOf(rich)[@"is_full"]) || ![TGFlattenCollectionOf(richBlocks) count];
				richIsRtl = TGFlattenBool(TGFlattenDictOf(rich)[@"is_rtl"]);
				NSDictionary *summary = TGRichMessageSummary(richBlocks);
				richKicker = [TGFlattenStringOf(TGFlattenDictOf(summary)[@"kicker"]) length] ? TGFlattenDictOf(summary)[@"kicker"] : nil;
				richTitle = [TGFlattenStringOf(TGFlattenDictOf(summary)[@"title"]) length] ? TGFlattenDictOf(summary)[@"title"] : nil;
				richSubtitle = [TGFlattenStringOf(TGFlattenDictOf(summary)[@"subtitle"]) length] ? TGFlattenDictOf(summary)[@"subtitle"] : nil;
				richSnippet = [TGFlattenStringOf(TGFlattenDictOf(summary)[@"snippet"]) length] ? TGFlattenDictOf(summary)[@"snippet"] : nil;
				richCoverFileId = [TGFlattenDictOf(summary)[@"coverFileId"] isKindOfClass:NSNumber.class]
					? TGFlattenDictOf(summary)[@"coverFileId"]
					: nil;
				richCoverW = [TGFlattenDictOf(summary)[@"coverW"] isKindOfClass:NSNumber.class]
					? TGFlattenDictOf(summary)[@"coverW"]
					: nil;
				richCoverH = [TGFlattenDictOf(summary)[@"coverH"] isKindOfClass:NSNumber.class]
					? TGFlattenDictOf(summary)[@"coverH"]
					: nil;
				extra = TGFlattenLength(richTitle) ? richTitle : TGStr_Attachment_Article();
				break;
			}
			case TDMessageContentKindMessageChecklist: {
				NSDictionary *list = TGFlattenDictOf(content)[@"list"];
				NSMutableString *lines = [NSMutableString stringWithFormat:@"%@\n",
					TGFlattenDictOf(TGFlattenDictOf(list)[@"title"])[@"text"] ?: TGStr_Attachment_Todo()];
				for (NSDictionary *task in TGFlattenCollectionOf(TGFlattenDictOf(list)[@"tasks"]))
					[lines appendFormat:@"%@ %@\n",
						[TGFlattenDictOf(task)[@"completed_by"] isKindOfClass:NSDictionary.class] ? @"☑" : @"☐",
						TGFlattenDictOf(TGFlattenDictOf(task)[@"text"])[@"text"] ?: @""];
				extra = [lines stringByTrimmingCharactersInSet:
						[NSCharacterSet whitespaceAndNewlineCharacterSet]];
				break;
			}
			case TDMessageContentKindUnknown:
			case TDMessageContentKindMessageBasicGroupChatCreate:
			case TDMessageContentKindMessageBotWriteAccessAllowed:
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
			case TDMessageContentKindMessageChecklistTasksAdded:
			case TDMessageContentKindMessageChecklistTasksDone:
			case TDMessageContentKindMessageContactRegistered:
			case TDMessageContentKindMessageCustomServiceAction:
			case TDMessageContentKindMessageDirectMessagePriceChanged:
			case TDMessageContentKindMessageForumTopicCreated:
			case TDMessageContentKindMessageForumTopicEdited:
			case TDMessageContentKindMessageForumTopicIsClosedToggled:
			case TDMessageContentKindMessageForumTopicIsHiddenToggled:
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
			case TDMessageContentKindMessageInviteVideoChatParticipants:
			case TDMessageContentKindMessageManagedBotCreated:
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
			case TDMessageContentKindMessageSuggestBirthdate:
			case TDMessageContentKindMessageSuggestProfilePhoto:
			case TDMessageContentKindMessageSuggestedPostApprovalFailed:
			case TDMessageContentKindMessageSuggestedPostApproved:
			case TDMessageContentKindMessageSuggestedPostDeclined:
			case TDMessageContentKindMessageSuggestedPostPaid:
			case TDMessageContentKindMessageSuggestedPostRefunded:
			case TDMessageContentKindMessageSupergroupChatCreate:
			case TDMessageContentKindMessageText:
			case TDMessageContentKindMessageUpgradedGift:
			case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
			case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
			case TDMessageContentKindMessageUsersShared:
			case TDMessageContentKindMessageVideoChatEnded:
			case TDMessageContentKindMessageVideoChatScheduled:
			case TDMessageContentKindMessageVideoChatStarted:
			case TDMessageContentKindMessageWebAppDataReceived:
			case TDMessageContentKindMessageWebAppDataSent:
				break;
		}
	}

	NSString *disappearingText = TGMessageDisappears(m)
		? TGDisappearingMediaLabel(ctype)
		: nil;
	NSString *caption = disappearingText ? @"" : TGFlattenDictOf(TGFlattenDictOf(content)[@"caption"])[@"text"];
	NSString *text;
	if (disappearingText)
		text = disappearingText;
	else if (TGFlattenLength(caption))
		text = caption;
	else if (TGFlattenLength(extra))
		text = extra;
	else if (photoFileId || contentKind == TDMessageContentKindMessageVoiceNote)
		text = @"";
	else
		text = TGMessagePreview(m, context);

	if (!isService && !photoFileId && !docFileId && !latitude &&
		!TGDrawableMessageKind(ctype)) {
		text = TGUnsupportedMessageTextValue();
		isService = NO;
	}

	if (!TGFlattenLength(text) && !photoFileId && !docFileId && !latitude &&
		contentKind != TDMessageContentKindMessageText) {
		text = TGUnsupportedMessageTextValue();
		isService = NO;
	}

	if (TGFlattenLength(restrictionReason)) {
		text = restrictionReason;
		caption = @"";
		isService = NO;
	}

	NSDictionary *formatted = [TGFlattenDictOf(content)[@"text"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(content)[@"text"]
		: ([TGFlattenDictOf(content)[@"caption"] isKindOfClass:NSDictionary.class]
				  ? TGFlattenDictOf(content)[@"caption"]
				  : nil);
	NSString *formattedBody = [TGFlattenDictOf(formatted)[@"text"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(formatted)[@"text"]
		: nil;
	NSArray *entities = (TGFlattenLength(formattedBody) && [TGFlattenStringOf(text) isEqualToString:formattedBody])
		? TGFlattenEntities(TGFlattenDictOf(formatted)[@"entities"])
		: @[];

	NSDictionary *replyTo = TGFlattenDictOf(m)[@"reply_to"];
	NSNumber *replyId = nil;
	int64_t replyChatId = 0;
	NSString *replyText = nil;
	NSArray *replyEntities = @[];
	NSString *replyKindLabel = nil;
	NSString *replyAuthor = nil;
	BOOL replyIsFragment = NO;
	switch (TDMessageReplyToKindForTypeName(TGFlattenDictOf(replyTo)[@"@type"])) {
		case TDMessageReplyToKindMessageReplyToMessage: {
			replyId = TGFlattenDictOf(replyTo)[@"message_id"];
			replyChatId = TGFlattenLongLong(TGFlattenDictOf(replyTo)[@"chat_id"]);

			NSDictionary *quote = [TGFlattenDictOf(replyTo)[@"quote"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(replyTo)[@"quote"]
				: nil;
			NSDictionary *quoted = [TGFlattenDictOf(quote)[@"text"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(quote)[@"text"]
				: nil;
			replyText = [TGFlattenDictOf(quoted)[@"text"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(quoted)[@"text"]
				: ([TGFlattenDictOf(quote)[@"text"] isKindOfClass:NSString.class] ? TGFlattenDictOf(quote)[@"text"] : nil);
			if (TGFlattenLength(replyText)) {
				replyEntities = TGFlattenEntities(TGFlattenDictOf(quoted)[@"entities"]);
				replyIsFragment = TGFlattenBool(TGFlattenDictOf(quote)[@"is_manual"]);
			}

			NSDictionary *replyContent = [TGFlattenDictOf(replyTo)[@"content"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(replyTo)[@"content"]
				: nil;
			if (replyContent) {
				replyKindLabel = TGMessageContentKindLabel(replyContent);
				if (!TGFlattenLength(replyText) && !TGMediaContentDisappears(replyContent)) {
					NSDictionary *replyFormatted =
						[TGFlattenDictOf(replyContent)[@"text"] isKindOfClass:NSDictionary.class]
						? TGFlattenDictOf(replyContent)[@"text"]
						: ([TGFlattenDictOf(replyContent)[@"caption"] isKindOfClass:NSDictionary.class]
								  ? TGFlattenDictOf(replyContent)[@"caption"]
								  : nil);
					NSString *replyBody = [TGFlattenDictOf(replyFormatted)[@"text"] isKindOfClass:NSString.class]
						? TGFlattenDictOf(replyFormatted)[@"text"]
						: nil;
					if (TGFlattenLength(replyBody)) {
						replyText = replyBody;
						replyEntities = TGFlattenEntities(TGFlattenDictOf(replyFormatted)[@"entities"]);
					}
				}
			}
			replyAuthor = TGReplyOriginName(context,
				[TGFlattenDictOf(replyTo)[@"origin"] isKindOfClass:NSDictionary.class]
					? TGFlattenDictOf(replyTo)[@"origin"]
					: nil);
			break;
		}
		case TDMessageReplyToKindMessageReplyToStory: {
			replyId = [TGFlattenDictOf(replyTo)[@"story_id"] isKindOfClass:NSNumber.class]
				? TGFlattenDictOf(replyTo)[@"story_id"]
				: nil;
			replyKindLabel = TGStr_Message_ReplyToStory();
			replyText = replyKindLabel;
			replyAuthor = TGServiceTitleForChat(context,
				TGFlattenLongLong(TGFlattenDictOf(replyTo)[@"story_poster_chat_id"]));
			break;
		}
		case TDMessageReplyToKindUnknown:
			break;
	}

	NSString *forwardFrom = nil;
	NSDictionary *forwardInfo = TGFlattenDictOf(m)[@"forward_info"];
	NSDictionary *origin = TGFlattenDictOf(forwardInfo)[@"origin"];
	NSString *originType = TGFlattenStringOf(TGFlattenDictOf(origin)[@"@type"]);
	int64_t forwardUserId = 0;
	int64_t forwardChatId = 0;
	int64_t forwardMessageId = 0;
	BOOL forwardIsChannel = NO;
	BOOL forwardIsHiddenUser = NO;
	switch (TDMessageOriginKindForTypeName(originType)) {
		case TDMessageOriginKindMessageOriginUser: {
			forwardUserId = TGFlattenLongLong(TGFlattenDictOf(origin)[@"sender_user_id"]);
			forwardFrom = (context.userName ? context.userName(forwardUserId) : nil)
				?: TGStr_Notification_ForwardFromUnknownUser();
			break;
		}
		case TDMessageOriginKindMessageOriginHiddenUser: {
			forwardFrom = TGFlattenDictOf(origin)[@"sender_name"];
			forwardIsHiddenUser = YES;
			break;
		}
		case TDMessageOriginKindMessageOriginChannel: {
			NSString *signature = TGFlattenStringOf(TGFlattenDictOf(origin)[@"author_signature"]);
			forwardFrom = TGFlattenLength(signature)
				? signature
				: TGStr_Notification_ForwardFromUnknownChannel();
			forwardChatId = TGFlattenLongLong(TGFlattenDictOf(origin)[@"chat_id"]);
			forwardMessageId = TGFlattenLongLong(TGFlattenDictOf(origin)[@"message_id"]);
			forwardIsChannel = YES;
			break;
		}
		case TDMessageOriginKindMessageOriginChat: {
			forwardFrom = TGFlattenDictOf(origin)[@"author_signature"]
				?: TGStr_Notification_ForwardFromUnknownChat();
			forwardChatId = TGFlattenLongLong(TGFlattenDictOf(origin)[@"sender_chat_id"]);
			break;
		}
		case TDMessageOriginKindUnknown:
			break;
	}

	NSDictionary *forwardSource = TGFlattenDictOf(forwardInfo)[@"source"];
	if ([forwardSource isKindOfClass:NSDictionary.class] && !forwardMessageId) {
		int64_t sourceChat = TGFlattenLongLong(TGFlattenDictOf(forwardSource)[@"chat_id"]);
		int64_t sourceMessage = TGFlattenLongLong(TGFlattenDictOf(forwardSource)[@"message_id"]);
		if (sourceChat && sourceMessage &&
			(!forwardChatId || forwardChatId == sourceChat)) {
			forwardChatId = sourceChat;
			forwardMessageId = sourceMessage;
		}
	}

	long long docSize = 0, docDownloaded = 0;
	BOOL docIsLocal = NO, docIsDownloading = NO;
	NSString *docPath = nil;
	if ([mainFile isKindOfClass:NSDictionary.class]) {
		if (context.rememberFileState)
			context.rememberFileState(mainFile);
		NSDictionary *fileState = context.fileState ? context.fileState(mainFile) : nil;
		docSize = TGFlattenLongLong(TGFlattenDictOf(fileState)[@"size"]);
		docDownloaded = TGFlattenLongLong(TGFlattenDictOf(fileState)[@"downloaded"]);
		docIsLocal = TGFlattenBool(TGFlattenDictOf(fileState)[@"complete"]);
		docIsDownloading = TGFlattenBool(TGFlattenDictOf(fileState)[@"active"]);
		docPath = TGFlattenDictOf(fileState)[@"path"];
	}

	static NSData *emptyWaveform = nil;
	if (!emptyWaveform)
		emptyWaveform = [NSData data];

	NSArray *reactionChips = TGReactionChips(context, m);
	NSDictionary *commentInfo = TGCommentInfo(m);

	NSDictionary *sending = [TGFlattenDictOf(m)[@"sending_state"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"sending_state"]
		: nil;
	NSString *sendingType = [TGFlattenDictOf(sending)[@"@type"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(sending)[@"@type"]
		: nil;
	NSString *sendState = @"sent";
	switch (TDMessageSendingStateKindForTypeName(sendingType)) {
		case TDMessageSendingStateKindMessageSendingStatePending:
			sendState = @"pending";
			break;
		case TDMessageSendingStateKindMessageSendingStateFailed:
			sendState = @"failed";
			break;
		case TDMessageSendingStateKindUnknown:
			break;
	}

	NSDictionary *destructType = [TGFlattenDictOf(m)[@"self_destruct_type"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"self_destruct_type"]
		: nil;
	TDMessageSelfDestructTypeKind destructKind = TDMessageSelfDestructTypeKindForTypeName(TGFlattenDictOf(destructType)[@"@type"]);
	BOOL viewOnce = destructKind == TDMessageSelfDestructTypeKindMessageSelfDestructTypeImmediately;
	NSInteger destructTimer = destructKind == TDMessageSelfDestructTypeKindMessageSelfDestructTypeTimer
		? TGFlattenInteger(TGFlattenDictOf(destructType)[@"self_destruct_time"])
		: 0;
	NSTimeInterval destructInRaw = TGFlattenDouble(TGFlattenDictOf(m)[@"self_destruct_in"]);
	NSTimeInterval destructAt = TGDestructDeadlineFromRemaining(destructInRaw,
		[NSDate timeIntervalSinceReferenceDate]);

	NSDictionary *suggestedPost = [TGFlattenDictOf(m)[@"suggested_post_info"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"suggested_post_info"]
		: nil;
	NSString *suggestedPostPrice = @"";
	NSString *suggestedPostState = @"";
	long long suggestedPostSendDate = 0;
	if (suggestedPost) {
		suggestedPostSendDate = TGFlattenLongLong(TGFlattenDictOf(suggestedPost)[@"send_date"]);
		NSDictionary *price = [TGFlattenDictOf(suggestedPost)[@"price"] isKindOfClass:NSDictionary.class]
			? TGFlattenDictOf(suggestedPost)[@"price"]
			: nil;
		NSString *priceType = [TGFlattenDictOf(price)[@"@type"] isKindOfClass:NSString.class]
			? TGFlattenDictOf(price)[@"@type"]
			: @"";
		switch (TDSuggestedPostPriceKindForTypeName(priceType)) {
			case TDSuggestedPostPriceKindSuggestedPostPriceStar:
				suggestedPostPrice = [NSString stringWithFormat:@"%@ stars",
					TGFlattenDictOf(price)[@"star_count"] ?: @0];
				break;
			case TDSuggestedPostPriceKindSuggestedPostPriceGram:
				suggestedPostPrice = [NSString stringWithFormat:@"%.2f TON",
					TGFlattenDouble(TGFlattenDictOf(price)[@"gram_cent_count"]) / 100.0];
				break;
			case TDSuggestedPostPriceKindUnknown:
				break;
		}
		NSString *stateType = [TGFlattenDictOf(TGFlattenDictOf(suggestedPost)[@"state"])[@"@type"] isKindOfClass:NSString.class]
			? TGFlattenDictOf(TGFlattenDictOf(suggestedPost)[@"state"])[@"@type"]
			: @"";
		switch (TDSuggestedPostStateKindForTypeName(stateType)) {
			case TDSuggestedPostStateKindSuggestedPostStatePending:
				suggestedPostState = @"pending";
				break;
			case TDSuggestedPostStateKindSuggestedPostStateApproved:
				suggestedPostState = @"approved";
				break;
			case TDSuggestedPostStateKindSuggestedPostStateDeclined:
				suggestedPostState = @"declined";
				break;
			case TDSuggestedPostStateKindUnknown:
				break;
		}
	}

	BOOL hasSensitiveContent = TGFlattenBool(TGFlattenDictOf(restrictionInfo)[@"has_sensitive_content"]) &&
		!context.ignoresSensitiveContentRestrictions;
	BOOL hasSpoiler = TGFlattenBool(TGFlattenDictOf(content)[@"has_spoiler"]) || hasSensitiveContent;

	NSDictionary *factCheck = [TGFlattenDictOf(m)[@"fact_check"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"fact_check"]
		: nil;
	NSDictionary *factCheckBody = [TGFlattenDictOf(factCheck)[@"text"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(factCheck)[@"text"]
		: nil;
	NSString *factCheckText = [TGFlattenDictOf(factCheckBody)[@"text"] isKindOfClass:NSString.class]
		? TGFlattenDictOf(factCheckBody)[@"text"]
		: @"";
	NSArray *factCheckEntities = TGFlattenEntities(TGFlattenDictOf(factCheckBody)[@"entities"]);

	NSDictionary *senderIdInfo = [TGFlattenDictOf(m)[@"sender_id"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(m)[@"sender_id"]
		: nil;
	BOOL senderIsChat = TDMessageSenderKindForTypeName(TGFlattenDictOf(senderIdInfo)[@"@type"]) == TDMessageSenderKindMessageSenderChat;
	int64_t senderChatId = senderIsChat ? TGFlattenLongLong(TGFlattenDictOf(senderIdInfo)[@"chat_id"]) : 0;
	NSNumber *senderId = senderIsChat ? @(0) : (TGFlattenDictOf(senderIdInfo)[@"user_id"] ?: @(0));

	BOOL slowModeActiveForChat =
		TGFlattenInteger(TGFlattenDictOf(context.chatsById[TGFlattenDictOf(m)[@"chat_id"]])[@"slowModeDelay"]) > 0;

	NSDictionary *flat = @{
		@"sendState" : sendState,
		@"sendErrorMessage" : TGSendFailureMessage(sending, slowModeActiveForChat) ?: @"",
		@"viewOnce" : @(viewOnce),
		@"destructTimer" : @(destructTimer),
		@"destructIn" : @(destructInRaw),
		@"destructAt" : @(destructAt),
		@"secretMedia" : @(TGFlattenBool(TGFlattenDictOf(content)[@"is_secret"])),
		@"hasSpoiler" : @(hasSpoiler),
		@"restrictionReason" : restrictionReason ?: @"",
		@"captionAboveMedia" : @(TGFlattenBool(TGFlattenDictOf(content)[@"show_caption_above_media"])),
		@"linkPreviewOptions" : ([TGFlattenDictOf(content)[@"link_preview_options"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(content)[@"link_preview_options"]
				: (id)[NSNull null]),
		@"replyMarkup" : ([TGFlattenDictOf(m)[@"reply_markup"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(m)[@"reply_markup"]
				: (id)[NSNull null]),
		@"canRetry" : TGFlattenDictOf(sending)[@"can_retry"] ?: @NO,
		@"needAnotherReplyQuote" : TGFlattenDictOf(sending)[@"need_another_reply_quote"] ?: @NO,
		@"needDropReply" : TGFlattenDictOf(sending)[@"need_drop_reply"] ?: @NO,
		@"requiredPaidMessageStarCount" : @(TGFlattenLongLong(TGFlattenDictOf(sending)[@"required_paid_message_star_count"])),
		@"canBeEdited" : @(TGFlattenBool(TGFlattenDictOf(m)[@"can_be_edited"])),
		@"id" : TGFlattenDictOf(m)[@"id"] ?: @(0),
		@"text" : text,
		@"entities" : entities,
		@"captionText" : ((!disappearingText &&
							  [TGFlattenDictOf(TGFlattenDictOf(content)[@"caption"])[@"text"] isKindOfClass:NSString.class])
				? TGFlattenDictOf(TGFlattenDictOf(content)[@"caption"])[@"text"]
				: @""),
		@"replyId" : replyId ?: [NSNull null],
		@"replyChatId" : [NSNumber numberWithLongLong:replyChatId],
		@"replyText" : replyText ?: @"",
		@"replyEntities" : replyEntities,
		@"replyKindLabel" : replyKindLabel ?: @"",
		@"replyAuthor" : replyAuthor ?: @"",
		@"replyIsFragment" : @(replyIsFragment),
		@"forward" : forwardFrom ?: @"",
		@"forwardUserId" : [NSNumber numberWithLongLong:forwardUserId],
		@"forwardChatId" : [NSNumber numberWithLongLong:forwardChatId],
		@"forwardMessageId" : [NSNumber numberWithLongLong:forwardMessageId],
		@"forwardIsChannel" : @(forwardIsChannel),
		@"forwardIsHiddenUser" : @(forwardIsHiddenUser),
		@"viaBotId" : [NSNumber numberWithLongLong:TGFlattenLongLong(TGFlattenDictOf(m)[@"via_bot_user_id"])],
		@"edited" : @(TGFlattenDouble(TGFlattenDictOf(m)[@"edit_date"]) > 0),
		@"kind" : ctype ?: @"",
		@"giftCode" : ([TGFlattenDictOf(content)[@"code"] isKindOfClass:NSString.class] ? TGFlattenDictOf(content)[@"code"] : @""),
		@"date" : TGFlattenDictOf(m)[@"date"] ?: @(0),
		@"outgoing" : TGFlattenDictOf(m)[@"is_outgoing"] ?: @NO,
		@"scheduled" : @(TGMessageIsScheduled(m)),
		@"photoId" : photoFileId ?: [NSNull null],
		@"photoWidth" : photoW ?: [NSNull null],
		@"photoHeight" : photoH ?: [NSNull null],
		@"photoSizes" : photoSizes ?: @[],
		@"minithumbnail" : ([minithumb isKindOfClass:NSDictionary.class]
				? minithumb
				: (id)[NSNull null]),
		@"docId" : docFileId ?: [NSNull null],
		@"docName" : docName ?: @"",
		@"stickerSetId" : [NSNumber numberWithLongLong:stickerSetId],
		@"docMime" : docMime ?: @"",
		@"caption" : caption ?: @"",
		@"docExtension" : TGDocumentExtension(docName, docMime),
		@"docSize" : @(docSize),
		@"docDownloadedSize" : @(docDownloaded),
		@"docLocal" : @(docIsLocal),
		@"docDownloading" : @(docIsDownloading),
		@"docPath" : docPath ?: @"",
		@"supportsStreaming" : @(supportsStreaming),
		@"contactFirstName" : TGFlattenDictOf(contactInfo)[@"first_name"] ?: @"",
		@"contactLastName" : TGFlattenDictOf(contactInfo)[@"last_name"] ?: @"",
		@"contactPhone" : TGFlattenDictOf(contactInfo)[@"phone_number"] ?: @"",
		@"contactVcard" : [TGFlattenDictOf(contactInfo)[@"vcard"] isKindOfClass:NSString.class] ? TGFlattenDictOf(contactInfo)[@"vcard"] : @"",
		@"contactUserId" : TGFlattenDictOf(contactInfo)[@"user_id"] ?: @0,
		@"venueTitle" : venueTitle ?: @"",
		@"venueAddress" : venueAddress ?: @"",
		@"livePeriod" : @(livePeriod),
		@"liveExpiresIn" : @(liveExpiresIn),
		@"liveExpiresAt" : @(liveExpiresAt),
		@"liveHeading" : @(liveHeading),
		@"audioTitle" : audioTitle ?: @"",
		@"audioPerformer" : audioPerformer ?: @"",
		@"albumCoverId" : albumCoverId ?: [NSNull null],
		@"audioSize" : audioSize ?: @0,
		@"audioIsLocal" : @(audioIsLocal),
		@"service" : @(isService),
		@"serviceNamesAuthor" : @(serviceNamesAuthor),
		@"serviceActor" : (isService ? actorName : @""),
		@"pinnedId" : pinnedTargetId ?: [NSNull null],
		@"oldBackgroundMessageId" : oldBackgroundMessageIdTarget ?: [NSNull null],
		@"onlyForSelf" : onlyForSelfTarget ?: @NO,
		@"backgroundId" : backgroundIdTarget ?: [NSNull null],

		@"albumId" : TGFlattenDictOf(m)[@"media_album_id"] ?: @"",
		@"reactionChips" : reactionChips,
		@"reactions" : context.reactionSummary ? (context.reactionSummary(reactionChips) ?: @"") : @"",
		@"duration" : duration ?: @0,
		@"waveform" : waveform ?: emptyWaveform,
		@"transcript" : transcript ?: [NSNull null],
		@"senderId" : senderId,
		@"senderChatId" : [NSNumber numberWithLongLong:senderChatId],
		@"channelPost" : TGFlattenDictOf(m)[@"is_channel_post"] ?: @NO,
		@"effectId" : TGFlattenDictOf(m)[@"effect_id"] ?: @0,
		@"signature" : ([TGFlattenDictOf(m)[@"author_signature"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(m)[@"author_signature"]
				: @""),
		@"views" : TGFlattenDictOf(TGFlattenDictOf(m)[@"interaction_info"])[@"view_count"] ?: @(0),
		@"commentCount" : TGFlattenDictOf(commentInfo)[@"count"] ?: @0,
		@"commentLastMessageId" : TGFlattenDictOf(commentInfo)[@"lastMessageId"] ?: @0,
		@"commentReplierIds" : TGFlattenDictOf(commentInfo)[@"replierIds"] ?: @[],
		@"hasCommentThread" : @(commentInfo != nil),
		@"lat" : latitude ?: [NSNull null],
		@"lon" : longitude ?: [NSNull null],
		@"callState" : callState ?: @"",
		@"callTitle" : callTitle ?: @"",
		@"callDuration" : @(callSeconds),
		@"isVideoCall" : @(isVideoCall),
		@"factCheckText" : factCheckText,
		@"factCheckEntities" : factCheckEntities,
		@"invoicePaid" : @(invoicePaid),
		@"invoiceReceiptMessageId" : invoiceReceiptMessageId,
		@"paidMediaUnlocked" : @(paidMediaUnlocked),
		@"paidMediaStarCount" : paidMediaStarCount,
		@"suggestedPostPrice" : suggestedPostPrice,
		@"suggestedPostState" : suggestedPostState,
		@"suggestedPostSendDate" : @(suggestedPostSendDate),
		@"isPaidStarSuggestedPost" : @(TGFlattenBool(TGFlattenDictOf(m)[@"is_paid_star_suggested_post"])),
		@"isPaidGramSuggestedPost" : @(TGFlattenBool(TGFlattenDictOf(m)[@"is_paid_gram_suggested_post"])),

		@"richMessageBlocks" : richBlocks ?: @[],
		@"richMessageIsFull" : @(richIsFull),
		@"richMessageIsRtl" : @(richIsRtl),
		@"richKicker" : richKicker ?: @"",
		@"richTitle" : richTitle ?: @"",
		@"richSubtitle" : richSubtitle ?: @"",
		@"richSnippet" : richSnippet ?: @"",
		@"richCoverFileId" : richCoverFileId ?: (id)[NSNull null],
		@"richCoverW" : richCoverW ?: (id)[NSNull null],
		@"richCoverH" : richCoverH ?: (id)[NSNull null],
	};

	NSDictionary *checklist = TGFlattenDictOf(content)[@"list"];
	if ([checklist isKindOfClass:NSDictionary.class]) {
		NSArray *rawTasks = TGFlattenDictOf(checklist)[@"tasks"];
		NSMutableArray *tasks = [NSMutableArray arrayWithCapacity:[TGFlattenCollectionOf(rawTasks) count]];
		for (NSDictionary *task in TGFlattenCollectionOf(rawTasks)) {
			if (![task isKindOfClass:NSDictionary.class])
				continue;
			BOOL done = [TGFlattenDictOf(task)[@"completed_by"] isKindOfClass:NSDictionary.class];
			[tasks addObject:@{
				@"id" : TGFlattenDictOf(task)[@"id"] ?: @0,
				@"text" : TGFlattenDictOf(TGFlattenDictOf(task)[@"text"])[@"text"] ?: @"",
				@"done" : @(done),
				@"completedByName" : (done ? TGServiceSenderName(context, TGFlattenDictOf(task)[@"completed_by"]) : nil) ?: @"",
			}];
		}
		NSMutableDictionary *withChecklist = [flat mutableCopy];
		withChecklist[@"checklistTitle"] = TGFlattenDictOf(TGFlattenDictOf(checklist)[@"title"])[@"text"]
			?: TGStr_Attachment_Todo();
		withChecklist[@"checklistTasks"] = tasks;
		withChecklist[@"checklistCanAdd"] = TGFlattenDictOf(checklist)[@"can_add_tasks"] ?: @NO;
		withChecklist[@"checklistCanMark"] = TGFlattenDictOf(checklist)[@"can_mark_tasks_as_done"] ?: @NO;
		withChecklist[@"checklistOthersCanAdd"] = TGFlattenDictOf(checklist)[@"others_can_add_tasks"] ?: @NO;
		withChecklist[@"checklistOthersCanMark"] = TGFlattenDictOf(checklist)[@"others_can_mark_tasks_as_done"] ?: @NO;
		return [withChecklist copy];
	}

	NSDictionary *poll = TGFlattenDictOf(content)[@"poll"];
	if (![poll isKindOfClass:NSDictionary.class])
		return flat;

	NSMutableDictionary *withPoll = [flat mutableCopy];
	[withPoll addEntriesFromDictionary:TGFlattenPollFields(poll, content)];
	return [withPoll copy];
}
