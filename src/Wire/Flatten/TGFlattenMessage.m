#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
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
	return TGL(@"Conversation.UnsupportedMediaPlaceholder",
		@"This message is not supported on your version of Telegram. Please update to the latest version."
		 "Please update to the latest version.");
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
		return TGL(@"Premium.GiftedTitle.Someone", @"Someone");
	NSString *name = context.userName ? context.userName(userId) : nil;
	if (TGFlattenLength(name))
		return name;
	name = TGServiceTitleForChat(context, userId);
	return TGFlattenLength(name) ? name : TGL(@"Premium.GiftedTitle.Someone", @"Someone");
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
		return TGL(@"Notification.UnknownUserListLowercase", @"someone");
	NSMutableArray *names = [NSMutableArray array];
	for (NSNumber *uid in TGFlattenCollectionOf(userIds))
		if ([uid isKindOfClass:NSNumber.class])
			[names addObject:TGServiceUserName(context, TGFlattenLongLong(uid))];
	return [TGFlattenCollectionOf(names) count] ? [names componentsJoinedByString:@", "]
					   : TGL(@"Notification.UnknownUserListLowercase", @"someone");
}

static NSString *TGServiceCountedWord(NSInteger count, NSString *singular) {
	if ([TGFlattenStringOf(singular) isEqualToString:@"second"])
		return TGLPlural(@"MessageTimer.Seconds", count, @"%ld second", @"%ld seconds");
	if ([TGFlattenStringOf(singular) isEqualToString:@"minute"])
		return TGLPlural(@"MessageTimer.Minutes", count, @"%ld minute", @"%ld minutes");
	if ([TGFlattenStringOf(singular) isEqualToString:@"hour"])
		return TGLPlural(@"MessageTimer.Hours", count, @"%ld hour", @"%ld hours");
	if ([TGFlattenStringOf(singular) isEqualToString:@"day"])
		return TGLPlural(@"MessageTimer.Days", count, @"%ld day", @"%ld days");
	if ([TGFlattenStringOf(singular) isEqualToString:@"week"])
		return TGLPlural(@"MessageTimer.Weeks", count, @"%ld week", @"%ld weeks");
	if ([TGFlattenStringOf(singular) isEqualToString:@"month"])
		return TGLPlural(@"MessageTimer.Months", count, @"%ld month", @"%ld months");
	if ([TGFlattenStringOf(singular) isEqualToString:@"task"])
		return TGLPlural(@"Notification.TodoTasks", count, @"%ld task", @"%ld tasks");
	if ([TGFlattenStringOf(singular) isEqualToString:@"winner"])
		return TGLPlural(@"Notification.GiveawayWinnersCount", count, @"%ld winner",
			@"%ld winners");
	return TGLPlural(@"Notification.PaidMessage.Messages", count, @"%ld message",
		@"%ld messages");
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
	return TGLPlural(@"Notification.StarsCount", (NSInteger)count, @"%lld Star", @"%lld Stars");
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
		return TGL(@"Notification.DateLater", @"later");
	return [TGDateUtils stringForDateAndTime:(int)stamp];
}

static NSString *TGServicePremiumLength(NSDictionary *content) {
	NSInteger months = TGFlattenInteger(TGFlattenDictOf(content)[@"month_count"]);
	if (months > 0)
		return TGServiceCountedWord(months, @"month");
	NSInteger days = TGFlattenInteger(TGFlattenDictOf(content)[@"day_count"]);
	if (days > 0)
		return TGServiceCountedWord(days, @"day");
	return TGL(@"Notification.PremiumGift.Title", @"Telegram Premium");
}

NSString *TGServiceCallTitle(NSDictionary *content, BOOL mine) {
	TDCallDiscardReasonKind reason = TDCallDiscardReasonKindForTypeName(TGFlattenDictOf(TGFlattenDictOf(content)[@"discard_reason"])[@"@type"]);
	BOOL video = TGFlattenBool(TGFlattenDictOf(content)[@"is_video"]);
	BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed;
	BOOL declined = reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;

	if (missed || declined)
		return mine ? (video ? TGL(@"Notification.VideoCallCanceled", @"Cancelled Video Call")
							 : TGL(@"Notification.CallCanceled", @"Cancelled Call"))
					: (video ? TGL(@"Notification.VideoCallMissed", @"Missed Video Call")
							 : TGL(@"Notification.CallMissed", @"Missed Call"));
	return mine ? (video ? TGL(@"Notification.VideoCallOutgoing", @"Outgoing Video Call")
						 : TGL(@"Notification.CallOutgoing", @"Outgoing Call"))
				: (video ? TGL(@"Notification.VideoCallIncoming", @"Incoming Video Call")
						 : TGL(@"Notification.CallIncoming", @"Incoming Call"));
}

static NSString *TGServiceCallLine(NSDictionary *content, BOOL mine) {
	TDCallDiscardReasonKind reason = TDCallDiscardReasonKindForTypeName(TGFlattenDictOf(TGFlattenDictOf(content)[@"discard_reason"])[@"@type"]);
	NSInteger seconds = TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]);
	BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed ||
		reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;
	NSString *title = TGServiceCallTitle(content, mine);

	if (!missed && seconds > 0)
		return [NSString stringWithFormat:TGL(@"Notification.CallTimeFormat", @"%@ (%@)"),
			title, TGServiceTimeWords(seconds)];
	return title;
}

NSString *TGServiceGroupCallTitle(NSDictionary *content, BOOL mine) {
	if (TGFlattenBool(TGFlattenDictOf(content)[@"was_missed"]))
		return mine ? TGL(@"Chat.CallMessage.DeclinedGroupCall", @"Declined Group Call")
					: TGL(@"Chat.CallMessage.MissedGroupCall", @"Missed Group Call");
	return mine ? TGL(@"Chat.CallMessage.OutgoingGroupCall", @"Outgoing Group Call")
				: TGL(@"Chat.CallMessage.IncomingGroupCall", @"Incoming Group Call");
}

static NSString *TGServiceGroupCallLine(NSDictionary *content, BOOL mine) {
	NSInteger seconds = TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]);
	NSString *title = TGServiceGroupCallTitle(content, mine);
	if (TGFlattenBool(TGFlattenDictOf(content)[@"is_active"]) || TGFlattenBool(TGFlattenDictOf(content)[@"was_missed"]))
		return title;
	if (seconds > 0)
		return [NSString stringWithFormat:TGL(@"Notification.CallTimeFormat", @"%@ (%@)"),
			title, TGServiceTimeWords(seconds)];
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
				word = TGL(@"Notification.PassportValuePersonalDetails", @"personal details");
				break;
			case TDPassportElementTypeKindPassportElementTypePassport:
			case TDPassportElementTypeKindPassportElementTypeInternalPassport:
			case TDPassportElementTypeKindPassportElementTypeDriverLicense:
			case TDPassportElementTypeKindPassportElementTypeIdentityCard:
				word = TGL(@"Notification.PassportValueProofOfIdentity", @"proof of identity");
				break;
			case TDPassportElementTypeKindPassportElementTypeAddress:
				word = TGL(@"Notification.PassportValueAddress", @"your address");
				break;
			case TDPassportElementTypeKindPassportElementTypeBankStatement:
			case TDPassportElementTypeKindPassportElementTypeUtilityBill:
			case TDPassportElementTypeKindPassportElementTypeRentalAgreement:
			case TDPassportElementTypeKindPassportElementTypePassportRegistration:
			case TDPassportElementTypeKindPassportElementTypeTemporaryRegistration:
				word = TGL(@"Notification.PassportValueProofOfAddress", @"proof of address");
				break;
			case TDPassportElementTypeKindPassportElementTypePhoneNumber:
				word = TGL(@"Notification.PassportValuePhone", @"phone number");
				break;
			case TDPassportElementTypeKindPassportElementTypeEmailAddress:
				word = TGL(@"Notification.PassportValueEmail", @"email address");
				break;
			case TDPassportElementTypeKindUnknown:
				break;
		}
		if (TGFlattenLength(word) && ![words containsObject:word])
			[words addObject:word];
	}
	return [TGFlattenCollectionOf(words) count] ? [words componentsJoinedByString:@", "]
					   : TGL(@"Notification.PassportValueDocuments", @"documents");
}

static NSString *TGServiceTopicLine(NSDictionary *content, NSString *ctype,
	NSString *actor, BOOL named) {
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageForumTopicCreated:
			return TGL(@"Notification.ForumTopicCreated", @"Topic created");
		case TDMessageContentKindMessageForumTopicEdited: {
			NSString *name = TGFlattenDictOf(content)[@"name"];
			BOOL iconEdited = TGFlattenBool(TGFlattenDictOf(content)[@"edit_icon_custom_emoji_id"]);
			if (TGFlattenLength(name) && iconEdited)
				return named
					? [NSString stringWithFormat:
							  TGL(@"Notification.ForumTopicRenamedAndIconChangedAuthor",
								  @"%@ changed the topic title to \"%@\" and changed the icon"),
							  actor, name]
					: [NSString stringWithFormat:TGL(@"Notification.ForumTopicRenamed",
												@"Topic renamed to \"%@\""),
						  name];
			if (TGFlattenLength(name))
				return named
					? [NSString stringWithFormat:TGL(@"Notification.ForumTopicRenamedAuthor",
												@"%@ changed the topic title to \"%@\""),
						  actor, name]
					: [NSString stringWithFormat:TGL(@"Notification.ForumTopicRenamed",
												@"Topic renamed to \"%@\""),
						  name];
			if (iconEdited)
				return named
					? [NSString stringWithFormat:
							  TGL(@"Notification.ForumTopicIconOnlyChangedAuthor",
								  @"%@ changed the topic icon"),
							  actor]
					: TGL(@"Notification.ForumTopicIconOnlyChanged", @"Topic icon changed");
			return nil;
		}
		case TDMessageContentKindMessageForumTopicIsClosedToggled: {
			BOOL closed = TGFlattenBool(TGFlattenDictOf(content)[@"is_closed"]);
			if (named)
				return closed
					? [NSString stringWithFormat:TGL(@"Notification.ForumTopicClosedAuthor",
												@"%@ closed topic"),
						  actor]
					: [NSString stringWithFormat:TGL(@"Notification.ForumTopicReopenedAuthor",
												@"%@ reopened topic"),
						  actor];
			return closed ? TGL(@"Notification.ForumTopicClosed", @"Topic closed")
						  : TGL(@"Notification.ForumTopicReopened", @"Topic reopened");
		}
		case TDMessageContentKindMessageForumTopicIsHiddenToggled: {
			BOOL hidden = TGFlattenBool(TGFlattenDictOf(content)[@"is_hidden"]);
			if (named)
				return hidden
					? [NSString stringWithFormat:TGL(@"Notification.ForumTopicHiddenAuthor",
												@"%@ hid the topic"),
						  actor]
					: [NSString stringWithFormat:TGL(@"Notification.ForumTopicUnhiddenAuthor",
												@"%@ unhid the topic"),
						  actor];
			return hidden ? TGL(@"Notification.ForumTopicHidden", @"Topic hidden")
						  : TGL(@"Notification.ForumTopicUnhidden", @"Topic unhidden");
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
				? [NSString stringWithFormat:TGL(@"Notification.PremiumGift.SentYou",
											@"You sent a gift for %@"),
					  length]
				: [NSString stringWithFormat:TGL(@"Notification.PremiumGift.Sent",
											@"%@ sent you a gift for %@"),
					  actor, length];
		}
		case TDMessageContentKindMessagePremiumGiftCode: {
			if (TGFlattenBool(TGFlattenDictOf(content)[@"is_from_giveaway"]))
				return TGL(@"Notification.GiftLink", @"You received a gift");
			NSString *length = TGServicePremiumLength(content);
			return mine
				? [NSString stringWithFormat:TGL(@"Notification.PremiumGift.SentYou",
											@"You sent a gift for %@"),
					  length]
				: [NSString stringWithFormat:TGL(@"Notification.PremiumGift.Sent",
											@"%@ sent you a gift for %@"),
					  actor, length];
		}
		case TDMessageContentKindMessageGiftedStars: {
			NSString *stars = TGServiceStars(TGFlattenLongLong(TGFlattenDictOf(content)[@"star_count"]));
			return mine
				? [NSString stringWithFormat:TGL(@"Notification.StarsGift.SentYou",
											@"You sent a gift for %@"),
					  stars]
				: [NSString stringWithFormat:TGL(@"Notification.StarsGift.Sent",
											@"%@ sent you a gift for %@"),
					  actor, stars];
		}
		case TDMessageContentKindMessageGiftedGrams: {
			long long grams = TGFlattenLongLong(TGFlattenDictOf(content)[@"gram_amount"]);
			NSString *amount = [NSString stringWithFormat:@"%.2f TON", grams / 1000000000.0];
			return mine
				? [NSString stringWithFormat:TGL(@"Notification.GiftedTon.SentYou",
											@"You sent a gift of %@"),
					  amount]
				: [NSString stringWithFormat:TGL(@"Notification.GiftedTon.Sent",
											@"%@ sent you a gift of %@"),
					  actor, amount];
		}
		case TDMessageContentKindMessageGiveawayPrizeStars:
			return TGL(@"Notification.StarsPrize", @"You received a gift");
		case TDMessageContentKindMessageGift: {
			NSString *sender = TGServiceSenderName(context, TGFlattenDictOf(content)[@"sender_id"]);
			return mine
				? [NSString stringWithFormat:TGL(@"Notification.Gift.SentYou",
											@"You sent a gift to %@"),
					  TGServiceSenderName(context, TGFlattenDictOf(content)[@"receiver_id"])]
				: [NSString stringWithFormat:TGL(@"Notification.Gift.Sent",
											@"%@ sent you a gift"),
					  sender];
		}
		case TDMessageContentKindMessageUpgradedGift:
			return mine
				? TGL(@"Notification.StarsGift.UpgradeSelf",
					  @"You turned a gift into a unique collectible")
				: [NSString stringWithFormat:TGL(@"Notification.StarsGift.Upgrade",
											@"%@ turned a gift into a unique collectible"),
					  actor];
		case TDMessageContentKindMessageRefundedUpgradedGift:
			return TGL(@"Notification.GiftUpgradeRefunded", @"The gift upgrade was refunded");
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
			return TGL(@"Chat.PinnedDescriptor.Photo", @"a photo");
		case TDMessageContentKindMessageVideo:
			return TGL(@"Chat.PinnedDescriptor.Video", @"a video");
		case TDMessageContentKindMessageVideoNote:
			return TGL(@"Chat.PinnedDescriptor.VideoMessage", @"a video message");
		case TDMessageContentKindMessageVoiceNote:
			return TGL(@"Chat.PinnedDescriptor.VoiceMessage", @"a voice message");
		case TDMessageContentKindMessageAudio:
			return TGL(@"Chat.PinnedDescriptor.MusicFile", @"a music file");
		case TDMessageContentKindMessageDocument:
			return TGL(@"Chat.PinnedDescriptor.File", @"a file");
		case TDMessageContentKindMessageAnimation:
			return TGL(@"Chat.PinnedDescriptor.GIF", @"a GIF");
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji:
			return TGL(@"Chat.PinnedDescriptor.Sticker", @"a sticker");
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageVenue:
			return TGL(@"Chat.PinnedDescriptor.Map", @"a map");
		case TDMessageContentKindMessageContact:
			return TGL(@"Chat.PinnedDescriptor.Contact", @"a contact");
		case TDMessageContentKindMessageGame:
			return TGL(@"Chat.PinnedDescriptor.Game", @"a game");
		case TDMessageContentKindMessagePoll:
			return TGL(@"Chat.PinnedDescriptor.Poll", @"a poll");
		case TDMessageContentKindMessageChecklist:
			return TGL(@"Chat.PinnedDescriptor.Checklist", @"a checklist");
		case TDMessageContentKindMessageRichMessage:
			return TGL(@"Chat.PinnedDescriptor.Article", @"an article");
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
	return [NSString stringWithFormat:TGL(@"Chat.PinnedNoticeFormat", @"%@ pinned %@"),
		actor, descriptor];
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
				line = TGL(@"Notification.CreatedChannel", @"Channel created");
			else if (TGFlattenLength(title) && named)
				line = [NSString stringWithFormat:TGL(@"Notification.CreatedChatWithTitle",
											@"%@ created the group \"%@\""),
					actor, title];
			else if (named)
				line = [NSString stringWithFormat:TGL(@"Notification.CreatedChat",
											@"%@ created a group"),
					actor];
			else
				line = TGL(@"Notification.CreatedGroup", @"Group created");
			break;
		}
		case TDMessageContentKindMessageChatChangeTitle: {
			NSString *title = TGFlattenDictOf(content)[@"title"] ?: @"";
			line = (named && !isChannel)
				? [NSString stringWithFormat:TGL(@"Notification.ChangedGroupName",
											@"%@ changed group name to \"%@\""),
					  actor, title]
				: [NSString stringWithFormat:TGL(@"Channel.MessageTitleUpdated",
											@"Channel renamed to \"%@\" "),
					  title];
			break;
		}
		case TDMessageContentKindMessageChatChangePhoto: {
			NSDictionary *chatPhoto = [TGFlattenDictOf(content)[@"photo"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(content)[@"photo"]
				: nil;
			BOOL animated = [TGFlattenDictOf(chatPhoto)[@"animation"] isKindOfClass:NSDictionary.class];
			if (isChannel)
				line = animated ? TGL(@"Channel.MessageVideoUpdated", @"Channel video updated")
								: TGL(@"Channel.MessagePhotoUpdated", @"Channel photo updated");
			else if (named)
				line = animated
					? [NSString stringWithFormat:TGL(@"Notification.ChangedGroupVideo",
												@"%@ changed group video"),
						  actor]
					: [NSString stringWithFormat:TGL(@"Notification.ChangedGroupPhoto",
												@"%@ changed group photo"),
						  actor];
			else
				line = animated ? TGL(@"Group.MessageVideoUpdated", @"Group video updated")
								: TGL(@"Group.MessagePhotoUpdated", @"Group photo updated");
			photo = chatPhoto;
			break;
		}
		case TDMessageContentKindMessageChatDeletePhoto: {
			if (isChannel)
				line = TGL(@"Channel.MessagePhotoRemoved", @"Channel photo removed");
			else if (named)
				line = [NSString stringWithFormat:TGL(@"Notification.RemovedGroupPhoto",
											@"%@ removed group photo"),
					actor];
			else
				line = TGL(@"Group.MessagePhotoRemoved", @"Group photo removed");
			break;
		}
		case TDMessageContentKindMessageChatAddMembers: {
			NSArray *added = TGFlattenDictOf(content)[@"member_user_ids"];
			int64_t actorId = TGServiceSenderId(TGFlattenDictOf(m)[@"sender_id"]);
			if ([TGFlattenCollectionOf(added) count] == 1 && TGFlattenLongLong(added[0]) == actorId)
				line = isChannel
					? [NSString stringWithFormat:TGL(@"Notification.JoinedChannel",
												@"%@ joined the channel"),
						  actor]
					: [NSString stringWithFormat:TGL(@"Notification.JoinedChat",
												@"%@ joined the group"),
						  actor];
			else
				line = [NSString stringWithFormat:TGL(@"Notification.Invited",
											@"%@ invited %@"),
					actor, TGServiceUserList(context, added)];
			break;
		}
		case TDMessageContentKindMessageChatDeleteMember: {
			int64_t goneId = TGFlattenLongLong(TGFlattenDictOf(content)[@"user_id"]);
			int64_t actorId = TGServiceSenderId(TGFlattenDictOf(m)[@"sender_id"]);
			if (goneId == actorId)
				line = isChannel
					? [NSString stringWithFormat:TGL(@"Notification.LeftChannel",
												@"%@ left the channel"),
						  actor]
					: [NSString stringWithFormat:TGL(@"Notification.LeftChat",
												@"%@ left the group"),
						  actor];
			else
				line = [NSString stringWithFormat:TGL(@"Notification.Kicked",
											@"%@ removed %@"),
					actor, TGServiceUserName(context, goneId)];
			break;
		}
		case TDMessageContentKindMessageChatJoinByLink: {
			line = mine
				? TGL(@"Notification.JoinedGroupByLinkYou",
					  @"You joined the group via invite link")
				: [NSString stringWithFormat:TGL(@"Notification.JoinedGroupByLink",
											@"%@ joined the group via invite link"),
					  actor];
			break;
		}
		case TDMessageContentKindMessageChatJoinByRequest: {
			if (mine)
				line = isChannel
					? TGL(@"Notification.JoinedChannelByRequestYou",
						  @"Your request to join the channel was approved")
					: TGL(@"Notification.JoinedGroupByRequestYou",
						  @"Your request to join the group was approved");
			else
				line = [NSString stringWithFormat:TGL(@"Notification.JoinedGroupByRequest",
											@"%@ was accepted to the group chat"),
					  actor];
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
			line = [NSString stringWithFormat:
					TGL(@"Notification.GroupCreatorChangePending",
						@"%2$@ will become the new main admin in 7 days if %1$@ does not return."),
				actor, heir];
			break;
		}
		case TDMessageContentKindMessageChatOwnerChanged: {
			line = [NSString stringWithFormat:
					TGL(@"Notification.GroupCreatorChangeApplied",
						@"%@ has transferred ownership of the group to %@."),
				actor,
				TGServiceUserName(context, TGFlattenLongLong(TGFlattenDictOf(content)[@"new_owner_user_id"]))];
			break;
		}
		case TDMessageContentKindMessageChatHasProtectedContentToggled: {
			BOOL protectionOn = TGFlattenBool(TGFlattenDictOf(content)[@"new_has_protected_content"]);
			if (protectionOn)
				line = mine
					? TGL(@"Notification.CopyProtection.EnabledYou",
						  @"You disabled sharing in this chat")
					: [NSString stringWithFormat:TGL(@"Notification.CopyProtection.Enabled",
												@"%1$@ disabled sharing in this chat"),
						  actor];
			else
				line = mine
					? TGL(@"Notification.CopyProtection.DisabledYou",
						  @"You enabled sharing in this chat")
					: [NSString stringWithFormat:TGL(@"Notification.CopyProtection.Disabled",
												@"%1$@ enabled sharing in this chat"),
						  actor];
			break;
		}
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: {
			line = mine
				? TGL(@"Notification.CopyProtection.RequestYou",
					  @"You suggested enabling sharing in this chat")
				: [NSString stringWithFormat:TGL(@"Notification.CopyProtection.Request",
											@"%@ would like to enable sharing in this chat"),
					  actor];
			break;
		}
		case TDMessageContentKindMessageChatAddedToCommunity: {
			NSString *title = TGServiceTitleForChat(context,
				TGFlattenLongLong(TGFlattenDictOf(content)[@"community_id"]));
			if (TGFlattenLength(title)) {
				if (isChannel)
					line = [NSString stringWithFormat:TGL(@"Notification.CommunityAddedChannel",
												@"The channel was added to %1$@ community"),
						  title];
				else if (mine)
					line = [NSString stringWithFormat:TGL(@"Notification.CommunityAddedGroupYou",
												@"You added this group to %1$@ community"),
						  title];
				else
					line = [NSString stringWithFormat:TGL(@"Notification.CommunityAddedGroup",
												@"%1$@ added this group to %2$@ community"),
						  actor, title];
			}
			break;
		}
		case TDMessageContentKindMessageChatRemovedFromCommunity: {
			if (isChannel)
				line = TGL(@"Notification.CommunityRemovedChannel",
					@"The channel was removed from a community");
			else
				line = mine
					? TGL(@"Notification.CommunityRemovedGroupYou",
						  @"You removed this group from a community")
					: [NSString stringWithFormat:TGL(@"Notification.CommunityRemovedGroup",
												@"%1$@ removed this group from a community"),
						  actor];
			break;
		}
		case TDMessageContentKindMessagePinMessage: {
			line = [NSString stringWithFormat:TGL(@"Message.PinnedGenericMessage",
										@"%@ pinned a message"),
				actor];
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
					? TGL(@"Notification.SecretChatMessageScreenshotSelf",
						  @"You took a screenshot!")
					: [NSString stringWithFormat:TGL(@"Notification.SecretChatMessageScreenshot",
												@"%@ took a screenshot!"),
						  actor];
			break;
		}
		case TDMessageContentKindMessageChatSetTheme: {
			NSString *theme = TGFlattenDictOf(content)[@"theme_name"];
			if (!TGFlattenLength(theme))
				line = mine
					? TGL(@"Notification.YouDisabledTheme", @"You disabled chat theme")
					: [NSString stringWithFormat:TGL(@"Notification.DisabledTheme",
												@"%@ disabled chat theme"),
						  actor];
			else
				line = mine
					? [NSString stringWithFormat:TGL(@"Notification.YouChangedTheme",
												@"You changed chat theme to %@"),
						  theme]
					: [NSString stringWithFormat:TGL(@"Notification.ChangedTheme",
												@"%@ changed chat theme to %@"),
						  actor, theme];
			break;
		}
		case TDMessageContentKindMessageChatSetBackground: {
			if (isChannel)
				line = TGL(@"Notification.ChannelChangedWallpaper", @"Channel set a new wallpaper");
			else if (mine)
				line = TGL(@"Notification.YouChangedWallpaper",
					@"You set a new wallpaper for this chat");
			else
				line = [NSString stringWithFormat:TGL(@"Notification.ChangedWallpaper",
											@"%@ set a new wallpaper for this chat"),
					actor];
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
					? [NSString stringWithFormat:
							  TGL(@"Conversation.AutoremoveTimerSetChannel",
								  @"Messages in this channel will be automatically deleted after %@"),
						  TGServiceTimeWords(seconds)]
					: TGL(@"Conversation.AutoremoveTimerRemovedChannel",
						  @"Messages in this channel will no longer be automatically deleted");
			} else if (!TGFlattenLength(line) && seconds > 0) {
				line = mine
					? [NSString stringWithFormat:
							  TGL(@"Conversation.AutoremoveTimerSetUserYou",
								  @"You set messages to automatically delete after %@"),
						  TGServiceTimeWords(seconds)]
					: [NSString stringWithFormat:
							  TGL(@"Conversation.AutoremoveTimerSetUser",
								  @"%@ set messages to automatically delete after %@"),
						  fromUser ? TGServiceUserName(context, fromUser) : actor,
						  TGServiceTimeWords(seconds)];
			} else if (!TGFlattenLength(line)) {
				line = mine
					? TGL(@"Conversation.AutoremoveTimerRemovedUserYou",
						  @"You disabled the auto-delete timer")
					: [NSString stringWithFormat:
							  TGL(@"Conversation.AutoremoveTimerRemovedUser",
								  @"%@ disabled the auto-delete timer"),
						  fromUser ? TGServiceUserName(context, fromUser) : actor];
			}
			break;
		}
		case TDMessageContentKindMessageChatBoost: {
			NSInteger boosts = TGFlattenInteger(TGFlattenDictOf(content)[@"boost_count"]);
			if (boosts > 1) {
				NSString *timesStr = TGLPlural(@"Notification.Boost.Times", boosts,
					@"%ld time", @"%ld times");
				line = mine
					? [NSString stringWithFormat:TGL(@"Notification.Boost.MultipleYou",
												@"You boosted the group %@"),
						  timesStr]
					: [NSString stringWithFormat:TGL(@"Notification.Boost.Multiple",
												@"%@ boosted the group %@"),
						  actor, timesStr];
			} else
				line = mine
					? TGL(@"Notification.Boost.SingleYou", @"You boosted the group")
					: [NSString stringWithFormat:TGL(@"Notification.Boost.Single",
												@"%@ boosted the group"),
						  actor];
			break;
		}
		case TDMessageContentKindMessageVideoChatStarted: {
			line = isChannel
				? TGL(@"Notification.LiveStreamStarted", @"Live stream started")
				: (named
						  ? [NSString stringWithFormat:TGL(@"Notification.VoiceChatStarted",
													  @"%@ started a voice chat"),
								actor]
						  : TGL(@"Notification.VoiceChatStartedChannel", @"Voice chat started"));
			break;
		}
		case TDMessageContentKindMessageVideoChatEnded: {
			NSString *length = TGServiceClockLength(
				TGFlattenInteger(TGFlattenDictOf(content)[@"duration"]));
			if (isChannel)
				line = [NSString stringWithFormat:TGL(@"Notification.LiveStreamEnded",
											@"Live stream ended (%@)"),
					length];
			else if (named)
				line = [NSString stringWithFormat:TGL(@"Notification.VoiceChatEndedGroup",
											@"%@ ended the voice chat (%@)"),
					actor, length];
			else
				line = [NSString stringWithFormat:TGL(@"Notification.VoiceChatEnded",
											@"Voice chat ended (%@)"),
					length];
			break;
		}
		case TDMessageContentKindMessageVideoChatScheduled: {
			NSString *when = TGServiceDateWords(
				TGFlattenDouble(TGFlattenDictOf(content)[@"start_date"]));
			if (isChannel)
				line = [NSString stringWithFormat:TGL(@"Notification.LiveStreamScheduled",
											@"Live stream scheduled for %@"),
					when];
			else if (named)
				line = [NSString stringWithFormat:TGL(@"Notification.VoiceChatScheduled",
											@"%@ scheduled a voice chat for %@"),
					actor, when];
			else
				line = [NSString stringWithFormat:TGL(@"Notification.VoiceChatScheduledChannel",
											@"Voice chat scheduled for %@"),
					when];
			break;
		}
		case TDMessageContentKindMessageInviteVideoChatParticipants: {
			NSArray *invited = TGFlattenDictOf(content)[@"user_ids"];
			BOOL invitedMe = NO;
			for (NSNumber *uid in TGFlattenCollectionOf(invited))
				if (TGFlattenLongLong(uid) == context.myUserId)
					invitedMe = YES;
			line = invitedMe
				? [NSString stringWithFormat:TGL(@"Notification.VoiceChatInvitationForYou",
											@"%@ invited you to the voice chat"),
					  actor]
				: [NSString stringWithFormat:TGL(@"Notification.VoiceChatInvitation",
											@"%@ invited %@ to the voice chat"),
					  actor, TGServiceUserList(context, invited)];
			break;
		}
		case TDMessageContentKindMessageContactRegistered: {
			line = [NSString stringWithFormat:TGL(@"Notification.Joined", @"%@ joined Telegram"),
				actor];
			break;
		}
		case TDMessageContentKindMessageCustomServiceAction: {
			line = TGFlattenDictOf(content)[@"text"];
			break;
		}
		case TDMessageContentKindMessageGameScore: {
			NSInteger score = TGFlattenInteger(TGFlattenDictOf(content)[@"score"]);
			line = mine
				? [NSString stringWithFormat:TGL(@"Notification.GameScoreYou", @"You scored %ld"),
					  (long)score]
				: [NSString stringWithFormat:TGL(@"Notification.GameScore", @"%@ scored %ld"),
					  actor, (long)score];
			break;
		}
		case TDMessageContentKindMessageManagedBotCreated: {
			line = [NSString stringWithFormat:TGL(@"Notification.ManagedBotCreated",
										@"%@ was added as a business bot"),
				TGServiceUserName(context, TGFlattenLongLong(TGFlattenDictOf(content)[@"bot_user_id"]))];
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
			line = [NSString stringWithFormat:
					TGL(@"Notification.PaymentSentNoTitle",
						@"You have just successfully transferred %@ to %@"),
				amount, who];
			break;
		}
		case TDMessageContentKindMessagePaymentRefunded: {
			line = [NSString stringWithFormat:TGL(@"Notification.PaidMessageRefund",
										@"%@ refunded you %@"),
				TGServiceSenderName(context, TGFlattenDictOf(content)[@"owner_id"]),
				TGServiceAmount(TGFlattenDictOf(content)[@"currency"],
					TGFlattenLongLong(TGFlattenDictOf(content)[@"total_amount"]))];
			break;
		}
		case TDMessageContentKindMessagePaidMessagesRefunded: {
			line = [NSString stringWithFormat:TGL(@"Notification.PaidMessageRefund",
										@"%@ refunded you %@"),
				actor, TGServiceStars(TGFlattenLongLong(TGFlattenDictOf(content)[@"star_count"]))];
			break;
		}
		case TDMessageContentKindMessagePaidMessagePriceChanged: {
			long long price = TGFlattenLongLong(TGFlattenDictOf(content)[@"paid_message_star_count"]);
			line = mine
				? [NSString stringWithFormat:TGL(@"Notification.PaidMessagePriceChangedYou",
											@"You changed price to %1$@ per message"),
					  TGServiceStars(price)]
				: [NSString stringWithFormat:TGL(@"Notification.PaidMessagePriceChanged",
											@"%1$@ changed price to %2$@ per message"),
					  actor, TGServiceStars(price)];
			break;
		}
		case TDMessageContentKindMessageDirectMessagePriceChanged: {
			if (!TGFlattenBool(TGFlattenDictOf(content)[@"is_enabled"]))
				line = [NSString stringWithFormat:TGL(@"Notification.ChannelMessageDisabled",
											@"%@ no longer accepts private messages"),
					actor];
			else {
				long long price = TGFlattenLongLong(TGFlattenDictOf(content)[@"paid_message_star_count"]);
				if (price > 0) {
					NSString *format = TGLPlural(@"Notification.ChannelMessagePriceChangedAndEnabledChannelMessage",
						(NSInteger)price, @"{name} now accepts private messages for %d star",
						@"{name} now accepts private messages for %d stars");
					line = [format stringByReplacingOccurrencesOfString:@"{name}"
										withString:actor];
				} else
					line = [NSString stringWithFormat:
							  TGL(@"Notification.ChannelMessagePriceZeroChangedAndEnabledChannelMessage",
								  @"%@ now accepts private messages"),
						  actor];
			}
			break;
		}
		case TDMessageContentKindMessageGiveawayCreated: {
			long long stars = TGFlattenLongLong(TGFlattenDictOf(content)[@"star_count"]);
			if (stars > 0)
				line = isChannel
					? [NSString stringWithFormat:
							  TGL(@"Notification.GiveawayStartedStars",
								  @"%1$@ just started a giveaway of %2$@ Telegram Stars for its followers."
								   "for its followers."),
							  actor, @(stars)]
					: [NSString stringWithFormat:
							  TGL(@"Notification.GiveawayStartedStarsGroup",
								  @"%1$@ just started a giveaway of %2$@ Telegram Stars for its members."
								   "for its members."),
							  actor, @(stars)];
			else
				line = isChannel
					? [NSString stringWithFormat:
							  TGL(@"Notification.GiveawayStarted",
								  @"%@ just started a giveaway of Telegram Premium subscriptions for its followers."
								   "for its followers."),
							  actor]
					: [NSString stringWithFormat:
							  TGL(@"Notification.GiveawayStartedGroup",
								  @"%@ just started a giveaway of Telegram Premium subscriptions for its members."
								   "for its members."),
							  actor];
			break;
		}
		case TDMessageContentKindMessageGiveawayCompleted: {
			NSInteger winners = TGFlattenInteger(TGFlattenDictOf(content)[@"winner_count"]);
			NSInteger unclaimed = TGFlattenInteger(TGFlattenDictOf(content)[@"unclaimed_prize_count"]);
			if (winners < 1)
				line = TGL(@"Notification.GiveawayCompletedNoWinners",
					@"Due to the giveaway terms, no winners could be selected.");
			else if (unclaimed > 0)
				line = [NSString stringWithFormat:
						TGL(@"Notification.GiveawayCompletedPartial",
							@"%@ of the giveaway were selected, %ld prizes went unclaimed."),
					TGServiceCountedWord(winners, @"winner"), (long)unclaimed];
			else
				line = [NSString stringWithFormat:
						TGL(@"Notification.GiveawayCompletedAllClaimed",
							@"%@ of the giveaway were randomly selected by Telegram."),
					TGServiceCountedWord(winners, @"winner")];
			break;
		}
		case TDMessageContentKindMessageProximityAlertTriggered: {
			NSInteger metres = TGFlattenInteger(TGFlattenDictOf(content)[@"distance"]);
			NSString *span = metres >= 1000
				? [NSString stringWithFormat:@"%.1f km", metres / 1000.0]
				: [NSString stringWithFormat:@"%ld m", (long)metres];
			line = [NSString stringWithFormat:TGL(@"Notification.ProximityReached",
										@"%@ is now within %@ from %@"),
				TGServiceSenderName(context, TGFlattenDictOf(content)[@"traveler_id"]), span,
				TGServiceSenderName(context, TGFlattenDictOf(content)[@"watcher_id"])];
			break;
		}
		case TDMessageContentKindMessageSuggestProfilePhoto: {
			line = TGL(@"Notification.SuggestedProfilePhoto", @"Suggested Profile Photo");
			photo = [TGFlattenDictOf(content)[@"photo"] isKindOfClass:NSDictionary.class]
				? TGFlattenDictOf(content)[@"photo"]
				: nil;
			break;
		}
		case TDMessageContentKindMessageSuggestBirthdate: {
			line = TGL(@"Notification.SuggestBirthdate", @"Suggested Date of Birth");
			break;
		}
		case TDMessageContentKindMessagePassportDataSent: {
			NSString *recipient = TGServiceTitleForChat(context,
				TGFlattenLongLong(TGFlattenDictOf(m)[@"chat_id"])) ?: actor;
			line = [NSString stringWithFormat:TGL(@"Notification.PassportValuesSentMessage",
										@"%1$@ received the following documents: %2$@"),
				recipient, TGServicePassportKinds(TGFlattenDictOf(content)[@"types"])];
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
					? [NSString stringWithFormat:TGL(@"Notification.PollAddedOption",
												@"%@ added the poll option \"%@\""),
						  actor, option]
					: [NSString stringWithFormat:TGL(@"Notification.PollDeletedOption",
												@"%@ removed the poll option \"%@\""),
						  actor, option];
			break;
		}
		case TDMessageContentKindMessageChecklistTasksDone: {
			NSInteger done = [TGFlattenCollectionOf(TGFlattenDictOf(content)[@"marked_as_done_task_ids"]) count];
			NSInteger undone = [TGFlattenCollectionOf(TGFlattenDictOf(content)[@"marked_as_not_done_task_ids"]) count];
			if (done)
				line = [NSString stringWithFormat:TGL(@"Notification.TodoMultipleCompleted",
											@"%@ marked %@ as done."),
					actor, TGServiceCountedWord(done, @"task")];
			else if (undone)
				line = [NSString stringWithFormat:TGL(@"Notification.TodoMultipleIncompleted",
											@"%@ marked %@ as undone."),
					actor, TGServiceCountedWord(undone, @"task")];
			break;
		}
		case TDMessageContentKindMessageChecklistTasksAdded: {
			line = [NSString stringWithFormat:TGL(@"Notification.ChecklistTasksAdded",
										@"%@ added %@ to the checklist"),
				actor, TGServiceCountedWord([TGFlattenCollectionOf(TGFlattenDictOf(content)[@"tasks"]) count], @"task")];
			break;
		}
		case TDMessageContentKindMessageSuggestedPostApproved: {
			line = mine ? TGL(@"Chat.PostApproval.Status.UserApproved", @"Your message was approved")
						: TGL(@"Chat.PostApproval.Status.AdminApproved", @"The message was approved");
			break;
		}
		case TDMessageContentKindMessageSuggestedPostDeclined: {
			NSString *declineComment = [TGFlattenDictOf(content)[@"comment"] isKindOfClass:NSString.class]
				? TGFlattenDictOf(content)[@"comment"]
				: @"";
			NSString *declineBase = mine ? TGL(@"Chat.PostApproval.Status.UserRejected", @"Your message was rejected")
										  : TGL(@"Chat.PostApproval.Status.AdminRejected", @"The message was rejected");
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
				? [NSString stringWithFormat:
					TGL(@"Chat.PostApproval.DetailStatus.UserApprovalFailed",
						@"Your post wasn't approved because you didn't have enough funds to pay %@"),
					failedAmount]
				: [NSString stringWithFormat:
					TGL(@"Chat.PostApproval.DetailStatus.AdminApprovalFailed",
						@"The post wasn't approved because the sender didn't have enough funds to pay %@"),
					failedAmount];
			break;
		}
		case TDMessageContentKindMessageSuggestedPostPaid: {
			NSString *channelName = TGServiceTitleForChat(context, TGFlattenLongLong(TGFlattenDictOf(m)[@"chat_id"]))
				?: TGL(@"ChatList.UnnamedChat", @"Chat");
			long long stars = TGPayStars(TGFlattenDictOf(content)[@"star_amount"]);
			NSString *amount = stars > 0
				? TGServiceStars(stars)
				: [NSString stringWithFormat:@"%.2f TON", TGFlattenLongLong(TGFlattenDictOf(content)[@"gram_amount"]) / 1000000000.0];
			line = [NSString stringWithFormat:
						TGL(@"Chat.PostApproval.DetailStatus.PostedPaid",
							@"%1$@ received %2$@ for publishing this post"),
				channelName, amount];
			break;
		}
		case TDMessageContentKindMessageSuggestedPostRefunded: {
			NSString *reason = TGFlattenStringOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"@type"]);
			if (TDSuggestedPostRefundReasonKindForTypeName(reason) == TDSuggestedPostRefundReasonKindSuggestedPostRefundReasonPostDeleted)
				line = TGL(@"Chat.PostApproval.DetailStatus.FailedDeleted",
					@"Suggested post was refunded because the message was deleted");
			else
				line = TGL(@"Chat.PostApproval.DetailStatus.PaymentRefunded",
					@"Suggested post was refunded because the payment for it was refunded");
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
	id pollQuestion = pollQuestionText ?: TGL(@"Watch.Message.Poll", @"Poll");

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
			return TGL(@"Message.Photo", @"Photo");
		case TDMessageContentKindMessageVideo:
			return TGL(@"Message.Video", @"Video");
		case TDMessageContentKindMessageAnimation:
			return TGL(@"Message.Animation", @"GIF");
		case TDMessageContentKindMessageVoiceNote:
			return TGL(@"Message.Audio", @"Voice message");
		case TDMessageContentKindMessageVideoNote:
			return TGL(@"Message.VideoMessage", @"Video Message");
		case TDMessageContentKindMessageContact:
			return TGL(@"Message.Contact", @"Contact");
		case TDMessageContentKindMessagePoll: {
			NSDictionary *poll = TGFlattenDictOf(content)[@"poll"];
			id questionText = TGFlattenDictOf(TGFlattenDictOf(poll)[@"question"])[@"text"] ?: TGFlattenDictOf(poll)[@"question"];
			return [questionText isKindOfClass:NSString.class] && [questionText length]
				? questionText
				: TGL(@"Watch.Message.Poll", @"Poll");
		}
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageVenue:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageLiveLocation:
			return TGL(@"Message.LiveLocation", @"Live location");
		case TDMessageContentKindMessageChecklist:
			return TGL(@"Attachment.Todo", @"Checklist");
		case TDMessageContentKindMessageCall:
			return TGServiceCallTitle(content, NO);
		case TDMessageContentKindMessageGroupCall:
			return TGServiceGroupCallTitle(content, NO);
		case TDMessageContentKindMessageStory:
			return TGL(@"Message.Story", @"Story");
		case TDMessageContentKindMessageGame:
			return TGL(@"Message.Game", @"Game");
		case TDMessageContentKindMessageInvoice: {
			id productTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"product_info"])[@"title"] ?: TGFlattenDictOf(content)[@"title"];
			return [productTitle isKindOfClass:NSString.class] && [productTitle length]
				? productTitle
				: TGL(@"Watch.Message.Invoice", @"Invoice");
		}
		case TDMessageContentKindMessageDice:
			return TGFlattenDictOf(content)[@"emoji"] ?: TGL(@"Message.Dice", @"Dice");
		case TDMessageContentKindMessageRichMessage:
			return TGL(@"Attachment.Article", @"Article");
		case TDMessageContentKindMessageExpiredPhoto:
			return TGL(@"Message.ImageExpired", @"Photo has expired");
		case TDMessageContentKindMessageExpiredVideo:
			return TGL(@"Message.VideoExpired", @"Video has expired");
		case TDMessageContentKindMessageExpiredVoiceNote:
			return TGL(@"Message.VoiceMessageExpired", @"Expired voice message");
		case TDMessageContentKindMessageExpiredVideoNote:
			return TGL(@"Message.VideoMessageExpired", @"Expired video message");
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageAudio:
			return TGMediaPreviewName(content) ?: TGL(@"Message.File", @"File");
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji: {
			NSString *emoji = contentKind == TDMessageContentKindMessageSticker
				? TGFlattenDictOf(TGFlattenDictOf(content)[@"sticker"])[@"emoji"]
				: TGFlattenDictOf(content)[@"emoji"];
			if ([emoji isKindOfClass:NSString.class] && TGFlattenLength(emoji))
				return [NSString stringWithFormat:TGL(@"Message.StickerText", @"Sticker %@"),
					emoji];
			return TGL(@"Message.Sticker", @"Sticker");
		}
		case TDMessageContentKindMessagePaidMedia:
			return TGL(@"Message.PaidMedia", @"Paid media");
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
			return TGL(@"Message.Photo", @"Photo");
		case TDMessageContentKindMessageVideo:
			return TGL(@"Message.Video", @"Video");
		case TDMessageContentKindMessageVoiceNote:
			return TGL(@"Message.Audio", @"Voice message");
		case TDMessageContentKindMessageVideoNote:
			return TGL(@"Message.VideoMessage", @"Video Message");
		case TDMessageContentKindMessageSticker:
			return TGL(@"Message.Sticker", @"Sticker");
		case TDMessageContentKindMessageDocument: {
			NSString *name = TGFlattenDictOf(TGFlattenDictOf(content)[@"document"])[@"file_name"];
			return ([name isKindOfClass:NSString.class] && TGFlattenLength(name))
				? name
				: TGL(@"Message.File", @"File");
		}
		case TDMessageContentKindMessageAudio: {
			NSString *title = TGFlattenDictOf(TGFlattenDictOf(content)[@"audio"])[@"title"];
			return ([title isKindOfClass:NSString.class] && TGFlattenLength(title))
				? title
				: TGL(@"SharedMedia.CategoryOther", @"Audio");
		}
		case TDMessageContentKindMessageAnimation:
			return TGL(@"Message.Animation", @"GIF");
		case TDMessageContentKindMessagePaidMedia:
			return TGL(@"Message.PaidMedia", @"Paid media");
		case TDMessageContentKindMessageUnsupported:
			return TGUnsupportedMessageTextValue();
		case TDMessageContentKindMessageAnimatedEmoji:
			return TGFlattenDictOf(content)[@"emoji"] ?: TGL(@"Message.Emoji", @"Emoji");
		case TDMessageContentKindMessageContact:
			return TGL(@"Message.Contact", @"Contact");
		case TDMessageContentKindMessageVenue:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageLocation:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageLiveLocation:
			return TGL(@"Message.LiveLocation", @"Live location");
		case TDMessageContentKindMessageCall:
			return TGServiceCallLine(content, TGFlattenBool(TGFlattenDictOf(message)[@"is_outgoing"]));
		case TDMessageContentKindMessageGroupCall:
			return TGServiceGroupCallLine(content, TGFlattenBool(TGFlattenDictOf(message)[@"is_outgoing"]));
		case TDMessageContentKindMessagePoll: {
			NSDictionary *poll = TGFlattenDictOf(content)[@"poll"];
			id questionText = TGFlattenDictOf(TGFlattenDictOf(poll)[@"question"])[@"text"] ?: TGFlattenDictOf(poll)[@"question"];
			return [questionText isKindOfClass:NSString.class] && [questionText length]
				? questionText
				: TGL(@"Watch.Message.Poll", @"Poll");
		}
		case TDMessageContentKindMessageRichMessage:
			return TGL(@"Attachment.Article", @"Article");
		case TDMessageContentKindMessageDice: {
			NSString *emoji = TGFlattenDictOf(content)[@"emoji"];
			return [emoji isKindOfClass:NSString.class] && TGFlattenLength(emoji)
				? emoji
				: TGL(@"Message.Dice", @"Dice");
		}
		case TDMessageContentKindMessageGame: {
			NSString *title = TGFlattenDictOf(TGFlattenDictOf(content)[@"game"])[@"title"];
			return [title isKindOfClass:NSString.class] && TGFlattenLength(title)
				? title
				: TGL(@"Message.Game", @"Game");
		}
		case TDMessageContentKindMessageInvoice: {
			id productTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"product_info"])[@"title"] ?: TGFlattenDictOf(content)[@"title"];
			return [productTitle isKindOfClass:NSString.class] && [productTitle length]
				? productTitle
				: TGL(@"Watch.Message.Invoice", @"Invoice");
		}
		case TDMessageContentKindMessageStory:
			return TGL(@"Message.Story", @"Story");
		case TDMessageContentKindMessageChecklist: {
			NSString *title = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"list"])[@"title"])[@"text"];
			return [title isKindOfClass:NSString.class] && TGFlattenLength(title)
				? title
				: TGL(@"Attachment.Todo", @"Checklist");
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
		TGFlattenLength(previewActor) ? previewActor : TGL(@"Premium.GiftedTitle.Someone", @"Someone"),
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
									  : (context.localizedFallback
												? context.localizedFallback(@"SharedMedia.CategoryOther", @"Audio")
												: @"Audio"));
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
					TGFlattenDictOf(content)[@"emoji"] ?: TGL(@"Message.Dice", @"Dice"), TGFlattenDictOf(content)[@"value"] ?: @""];
				break;
			}
			case TDMessageContentKindMessageGame: {
				extra = [NSString stringWithFormat:TGL(@"Message.GameWithTitle", @"Game: %@"),
					TGFlattenDictOf(TGFlattenDictOf(content)[@"game"])[@"title"] ?: @""];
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
				id question = questionText ?: TGL(@"Watch.Message.Poll", @"Poll");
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
				[lines appendString:TGLPlural(@"MessagePoll.VotedCount", total, @"%ld voted", @"%ld voted")];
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
				extra = TGL(@"Message.LiveLocation", @"Live location");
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
				NSString *invoiceTitle = productTitle ?: TGL(@"Watch.Message.Invoice", @"Invoice");
				NSString *amountLine = amount > 0
					? [NSString stringWithFormat:@"%.2f %@", amount / 100.0, currency]
					: nil;
				extra = TGFlattenLength(amountLine)
					? [NSString stringWithFormat:@"%@\n%@%@", invoiceTitle, amountLine,
						  invoicePaid ? TGL(@"Message.InvoicePaidSuffix", @" - Paid") : @""]
					: invoiceTitle;
				break;
			}
			case TDMessageContentKindMessageStory: {
				extra = TGL(@"Message.Story", @"Story");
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
				extra = [NSString stringWithFormat:TGL(@"Message.PaidMediaSummary",
											@"Paid media, %@ stars%@"),
					paidMediaStarCount,
					paidMediaUnlocked ? TGL(@"Message.PaidMediaUnlockedSuffix", @" - Unlocked") : @""];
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
				extra = TGFlattenLength(richTitle) ? richTitle : (context.localizedFallback ? context.localizedFallback(@"Attachment.Article", @"Article") : @"Article");
				break;
			}
			case TDMessageContentKindMessageChecklist: {
				NSDictionary *list = TGFlattenDictOf(content)[@"list"];
				NSMutableString *lines = [NSMutableString stringWithFormat:@"%@\n",
					TGFlattenDictOf(TGFlattenDictOf(list)[@"title"])[@"text"] ?: TGL(@"Attachment.Todo", @"Checklist")];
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
			replyKindLabel = TGL(@"Message.ReplyToStory", @"Reply to Story");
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
				?: TGL(@"Notification.ForwardFromUnknownUser", @"a user");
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
				: TGL(@"Notification.ForwardFromUnknownChannel", @"a channel");
			forwardChatId = TGFlattenLongLong(TGFlattenDictOf(origin)[@"chat_id"]);
			forwardMessageId = TGFlattenLongLong(TGFlattenDictOf(origin)[@"message_id"]);
			forwardIsChannel = YES;
			break;
		}
		case TDMessageOriginKindMessageOriginChat: {
			forwardFrom = TGFlattenDictOf(origin)[@"author_signature"]
				?: TGL(@"Notification.ForwardFromUnknownChat", @"a chat");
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
			?: TGL(@"Attachment.Todo", @"Checklist");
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
