#import "TGServiceLine.h"
#import "TGFlattenContext.h"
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

typedef NS_ENUM(NSInteger, TGServiceCountedUnit) {
	TGServiceCountedUnitSecond,
	TGServiceCountedUnitMinute,
	TGServiceCountedUnitHour,
	TGServiceCountedUnitDay,
	TGServiceCountedUnitWeek,
	TGServiceCountedUnitMonth,
	TGServiceCountedUnitTask,
	TGServiceCountedUnitWinner
};

NSString *TGUnsupportedMessageTextValue(void) {
	return TGStr_Conversation_UnsupportedMediaPlaceholder();
}

BOOL TGDrawableMessageKind(NSString *ctype) {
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
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageContact:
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
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
			return YES;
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
		case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer: case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVideoChatEnded: case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageWebAppDataReceived: case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return NO;
}

NSString *TGServiceTitleForChat(TGFlattenContext *context, int64_t chatId) {
	if (!chatId)
		return nil;
	NSString *title = context.chatsById[@(chatId)].title;
	return title.length ? title : nil;
}

NSString *TGServiceUserName(TGFlattenContext *context, int64_t userId) {
	if (!userId)
		return TGStr_Premium_GiftedTitle_Someone();
	NSString *name = context.userName ? context.userName(userId) : nil;
	if (TGFlattenLength(name))
		return name;
	name = TGServiceTitleForChat(context, userId);
	return TGFlattenLength(name) ? name : TGStr_Premium_GiftedTitle_Someone();
}

static NSString *TGServiceUserList(TGFlattenContext *context, NSArray<NSNumber *> *userIds) {
	NSMutableArray *names = [NSMutableArray array];
	for (NSNumber *uid in userIds)
		[names addObject:TGServiceUserName(context, uid.longLongValue)];
	return names.count ? [names componentsJoinedByString:@", "] : TGStr_Notification_UnknownUserListLowercase();
}

static NSString *TGServiceCountedWord(NSInteger count, TGServiceCountedUnit unit) {
	switch (unit) {
		case TGServiceCountedUnitSecond:
			return TGStr_MessageTimer_Seconds(count);
		case TGServiceCountedUnitMinute:
			return TGStr_MessageTimer_Minutes(count);
		case TGServiceCountedUnitHour:
			return TGStr_MessageTimer_Hours(count);
		case TGServiceCountedUnitDay:
			return TGStr_MessageTimer_Days(count);
		case TGServiceCountedUnitWeek:
			return TGStr_MessageTimer_Weeks(count);
		case TGServiceCountedUnitMonth:
			return TGStr_MessageTimer_Months(count);
		case TGServiceCountedUnitTask:
			return TGStr_Notification_TodoTasks(count);
		case TGServiceCountedUnitWinner:
			return TGStr_Notification_GiveawayWinnersCount(count);
	}
	return nil;
}

NSString *TGServiceTimeWords(NSInteger seconds) {
	if (seconds < 1)
		return TGServiceCountedWord(0, TGServiceCountedUnitSecond);
	if (seconds < 60)
		return TGServiceCountedWord(seconds, TGServiceCountedUnitSecond);
	if (seconds < 3600)
		return TGServiceCountedWord(seconds / 60, TGServiceCountedUnitMinute);
	if (seconds < 86400)
		return TGServiceCountedWord(seconds / 3600, TGServiceCountedUnitHour);
	if (seconds < 7 * 86400)
		return TGServiceCountedWord(seconds / 86400, TGServiceCountedUnitDay);
	if (seconds < 31 * 86400)
		return TGServiceCountedWord(seconds / (7 * 86400), TGServiceCountedUnitWeek);
	return TGServiceCountedWord(seconds / (30 * 86400), TGServiceCountedUnitMonth);
}

static NSString *TGServiceClockLength(NSInteger seconds) {
	return TGDurationText(seconds);
}

static NSString *TGServiceStars(long long count) {
	return TGStr_Notification_StarsCount((NSInteger)count);
}

static NSString *TGServiceAmount(NSString *currency, long long amount) {
	if ([currency isEqualToString:@"XTR"])
		return TGServiceStars(amount);
	if (!currency.length)
		return TGPayDecimalAmount(amount, currency);
	return [NSString stringWithFormat:@"%@ %@", TGPayDecimalAmount(amount, currency), currency];
}

static NSString *TGServiceDateWords(NSTimeInterval stamp) {
	if (stamp < 1)
		return TGStr_Notification_DateLater();
	return [TGDateUtils stringForDateAndTime:(int)stamp];
}

static NSString *TGServicePremiumLength(int32_t months, int32_t days) {
	if (months > 0)
		return TGServiceCountedWord(months, TGServiceCountedUnitMonth);
	if (days > 0)
		return TGServiceCountedWord(days, TGServiceCountedUnitDay);
	return TGStr_Notification_PremiumGift_Title();
}

NSString *TGServiceCallLine(TDMessageCall *call, BOOL mine) {
	TDCallDiscardReasonKind reason = call.discardReason.kind;
	BOOL missed = reason == TDCallDiscardReasonKindCallDiscardReasonMissed ||
		reason == TDCallDiscardReasonKindCallDiscardReasonDeclined;
	NSString *title = TGServiceCallTitle(call, mine);

	if (!missed && call.duration > 0)
		return TGStr_Notification_CallTimeFormat(title, TGServiceTimeWords(call.duration));
	return title;
}

NSString *TGServiceGroupCallLine(TDMessageGroupCall *call, BOOL mine) {
	NSString *title = TGServiceGroupCallTitle(call, mine);
	if (call.isActive || call.wasMissed)
		return title;
	if (call.duration > 0)
		return TGStr_Notification_CallTimeFormat(title, TGServiceTimeWords(call.duration));
	return title;
}

static NSString *TGServicePassportKinds(NSArray<TDPassportElementType *> *types) {
	NSMutableArray *words = [NSMutableArray array];
	for (TDPassportElementType *type in types) {
		NSString *word = nil;
		switch (type.kind) {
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

static NSString *TGServiceTopicLine(TDMessageContent *content, NSString *actor, BOOL named) {
	switch (content.kind) {
		case TDMessageContentKindMessageForumTopicCreated:
			return TGStr_Notification_ForumTopicCreated();
		case TDMessageContentKindMessageForumTopicEdited: {
			NSString *name = ((TDMessageForumTopicEdited *)content).name;
			BOOL iconEdited = ((TDMessageForumTopicEdited *)content).editIconCustomEmojiId;
			if (name.length && iconEdited)
				return named
					? TGStr_Notification_ForumTopicRenamedAndIconChangedAuthor(actor, name)
					: TGStr_Notification_ForumTopicRenamed(name);
			if (name.length)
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
			BOOL closed = ((TDMessageForumTopicIsClosedToggled *)content).isClosed;
			if (named)
				return closed
					? TGStr_Notification_ForumTopicClosedAuthor(actor)
					: TGStr_Notification_ForumTopicReopenedAuthor(actor);
			return closed ? TGStr_Notification_ForumTopicClosed()
						  : TGStr_Notification_ForumTopicReopened();
		}
		case TDMessageContentKindMessageForumTopicIsHiddenToggled: {
			BOOL hidden = ((TDMessageForumTopicIsHiddenToggled *)content).isHidden;
			if (named)
				return hidden
					? TGStr_Notification_ForumTopicHiddenAuthor(actor)
					: TGStr_Notification_ForumTopicUnhiddenAuthor(actor);
			return hidden ? TGStr_Notification_ForumTopicHidden()
						  : TGStr_Notification_ForumTopicUnhidden();
		}
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageAnimatedEmoji: case TDMessageContentKindMessageAnimation: case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageBotWriteAccessAllowed: case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddedToCommunity: case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto: case TDMessageContentKindMessageChatChangeTitle: case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto: case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink: case TDMessageContentKindMessageChatJoinByRequest: case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged: case TDMessageContentKindMessageChatOwnerLeft: case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground: case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared: case TDMessageContentKindMessageChatUpgradeFrom: case TDMessageContentKindMessageChatUpgradeTo: case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded: case TDMessageContentKindMessageChecklistTasksDone: case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered: case TDMessageContentKindMessageCustomServiceAction: case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged: case TDMessageContentKindMessageDocument: case TDMessageContentKindMessageExpiredPhoto: case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote: case TDMessageContentKindMessageExpiredVoiceNote: case TDMessageContentKindMessageGame: case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift: case TDMessageContentKindMessageGiftedGrams: case TDMessageContentKindMessageGiftedPremium: case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayCompleted: case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars: case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageGroupCall:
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
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected: case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVenue: case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoChatEnded: case TDMessageContentKindMessageVideoChatScheduled: case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote: case TDMessageContentKindMessageWebAppDataReceived: case TDMessageContentKindMessageWebAppDataSent:
			break;
	}
	return nil;
}

int64_t TGServiceTypedSenderId(TDMessageSender *sender) {
	if ([sender isKindOfClass:TDMessageSenderChat.class])
		return ((TDMessageSenderChat *)sender).chatId;
	return [sender isKindOfClass:TDMessageSenderUser.class] ? ((TDMessageSenderUser *)sender).userId : 0;
}

static NSString *TGServiceGiftLine(TGFlattenContext *context, TDMessageContent *content, NSString *actor, BOOL mine) {
	switch (content.kind) {
		case TDMessageContentKindMessageGiftedPremium: {
			NSString *length = TGServicePremiumLength(((TDMessageGiftedPremium *)content).monthCount, ((TDMessageGiftedPremium *)content).dayCount);
			return mine
				? TGStr_Notification_PremiumGift_SentYou(length)
				: TGStr_Notification_PremiumGift_Sent(actor, length);
		}
		case TDMessageContentKindMessagePremiumGiftCode: {
			if (((TDMessagePremiumGiftCode *)content).isFromGiveaway)
				return TGStr_Notification_GiftLink();
			NSString *length = TGServicePremiumLength(((TDMessagePremiumGiftCode *)content).monthCount, ((TDMessagePremiumGiftCode *)content).dayCount);
			return mine
				? TGStr_Notification_PremiumGift_SentYou(length)
				: TGStr_Notification_PremiumGift_Sent(actor, length);
		}
		case TDMessageContentKindMessageGiftedStars: {
			NSString *stars = TGServiceStars(((TDMessageGiftedStars *)content).starCount);
			return mine
				? TGStr_Notification_StarsGift_SentYou(stars)
				: TGStr_Notification_StarsGift_Sent(actor, stars);
		}
		case TDMessageContentKindMessageGiftedGrams: {
			NSString *amount = [NSString stringWithFormat:@"%.2f TON", ((TDMessageGiftedGrams *)content).gramAmount / 1000000000.0];
			return mine
				? TGStr_Notification_GiftedTon_SentYou(amount)
				: TGStr_Notification_GiftedTon_Sent(actor, amount);
		}
		case TDMessageContentKindMessageGiveawayPrizeStars:
			return TGStr_Notification_StarsPrize();
		case TDMessageContentKindMessageGift:
			return mine
				? TGStr_Notification_Gift_SentYou(TGServiceUserName(context, TGServiceTypedSenderId(((TDMessageGift *)content).receiverId)))
				: TGStr_Notification_Gift_Sent(TGServiceUserName(context, TGServiceTypedSenderId(((TDMessageGift *)content).senderId)));
		case TDMessageContentKindMessageUpgradedGift:
			return mine
				? TGStr_Notification_StarsGift_UpgradeSelf()
				: TGStr_Notification_StarsGift_Upgrade(actor);
		case TDMessageContentKindMessageRefundedUpgradedGift:
			return TGStr_Notification_GiftUpgradeRefunded();
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageAnimatedEmoji: case TDMessageContentKindMessageAnimation: case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageBotWriteAccessAllowed: case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddedToCommunity: case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto: case TDMessageContentKindMessageChatChangeTitle: case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto: case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink: case TDMessageContentKindMessageChatJoinByRequest: case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged: case TDMessageContentKindMessageChatOwnerLeft: case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground: case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared: case TDMessageContentKindMessageChatUpgradeFrom: case TDMessageContentKindMessageChatUpgradeTo: case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded: case TDMessageContentKindMessageChecklistTasksDone: case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered: case TDMessageContentKindMessageCustomServiceAction: case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged: case TDMessageContentKindMessageDocument: case TDMessageContentKindMessageExpiredPhoto: case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote: case TDMessageContentKindMessageExpiredVoiceNote: case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited: case TDMessageContentKindMessageForumTopicIsClosedToggled: case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame: case TDMessageContentKindMessageGameScore: case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated: case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants: case TDMessageContentKindMessageInvoice: case TDMessageContentKindMessageLiveLocation: case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated: case TDMessageContentKindMessagePaidMedia: case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded: case TDMessageContentKindMessagePassportDataReceived: case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded: case TDMessageContentKindMessagePaymentSuccessful: case TDMessageContentKindMessagePaymentSuccessfulBot: case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessagePinMessage: case TDMessageContentKindMessagePoll: case TDMessageContentKindMessagePollOptionAdded: case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessageProximityAlertTriggered: case TDMessageContentKindMessageRichMessage: case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice: case TDMessageContentKindMessageSticker: case TDMessageContentKindMessageStory: case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed: case TDMessageContentKindMessageSuggestedPostApproved: case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid: case TDMessageContentKindMessageSuggestedPostRefunded: case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSupergroupChatCreate: case TDMessageContentKindMessageText: case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer: case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected: case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue: case TDMessageContentKindMessageVideo: case TDMessageContentKindMessageVideoChatEnded: case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageVideoNote: case TDMessageContentKindMessageVoiceNote: case TDMessageContentKindMessageWebAppDataReceived:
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
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageBasicGroupChatCreate: case TDMessageContentKindMessageBotWriteAccessAllowed: case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddedToCommunity: case TDMessageContentKindMessageChatAddMembers: case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto: case TDMessageContentKindMessageChatChangeTitle: case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto: case TDMessageContentKindMessageChatHasProtectedContentDisableRequested: case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink: case TDMessageContentKindMessageChatJoinByRequest: case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged: case TDMessageContentKindMessageChatOwnerLeft: case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground: case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared: case TDMessageContentKindMessageChatUpgradeFrom: case TDMessageContentKindMessageChatUpgradeTo: case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone: case TDMessageContentKindMessageContactRegistered: case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice: case TDMessageContentKindMessageDirectMessagePriceChanged: case TDMessageContentKindMessageExpiredPhoto: case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote: case TDMessageContentKindMessageExpiredVoiceNote: case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited: case TDMessageContentKindMessageForumTopicIsClosedToggled: case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGameScore: case TDMessageContentKindMessageGift: case TDMessageContentKindMessageGiftedGrams: case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessageGiftedStars: case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayCompleted: case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars: case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants: case TDMessageContentKindMessageInvoice: case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaidMedia: case TDMessageContentKindMessagePaidMessagePriceChanged: case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived: case TDMessageContentKindMessagePassportDataSent: case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful: case TDMessageContentKindMessagePaymentSuccessfulBot: case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePollOptionAdded: case TDMessageContentKindMessagePollOptionDeleted: case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered: case TDMessageContentKindMessageRefundedUpgradedGift: case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice: case TDMessageContentKindMessageStory: case TDMessageContentKindMessageSuggestBirthdate: case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved: case TDMessageContentKindMessageSuggestedPostDeclined: case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded: case TDMessageContentKindMessageSuggestProfilePhoto: case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText: case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported: case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected: case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled: case TDMessageContentKindMessageVideoChatStarted: case TDMessageContentKindMessageWebAppDataReceived:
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

NSString *TGServiceLine(TGFlattenContext *context, TDMessage *message, NSString *ctype,
	NSString *actor, BOOL named, BOOL mine,
	BOOL isChannel, BOOL isSecretChat) {
	if (!TGFlattenLength(ctype) || TGDrawableMessageKind(ctype))
		return nil;

	NSString *line = nil;

	TDMessageContent *typed = message.content;
	TDMessageContentKind contentKind = typed.kind;
	switch (contentKind) {
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageSupergroupChatCreate: {
			NSString *title = contentKind == TDMessageContentKindMessageBasicGroupChatCreate ? ((TDMessageBasicGroupChatCreate *)typed).title : ((TDMessageSupergroupChatCreate *)typed).title;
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
			NSString *title = ((TDMessageChatChangeTitle *)typed).title;
			line = (named && !isChannel)
				? TGStr_Notification_ChangedGroupName(actor, title)
				: TGStr_Channel_MessageTitleUpdated(title);
			break;
		}
		case TDMessageContentKindMessageChatChangePhoto: {
			BOOL animated = ((TDMessageChatChangePhoto *)typed).photo.animation != nil;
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
			break;
		}
		case TDMessageContentKindMessageChatDeletePhoto:
			if (isChannel)
				line = TGStr_Channel_MessagePhotoRemoved();
			else if (named)
				line = TGStr_Notification_RemovedGroupPhoto(actor);
			else
				line = TGStr_Group_MessagePhotoRemoved();
			break;
		case TDMessageContentKindMessageChatAddMembers: {
			NSArray<NSNumber *> *added = ((TDMessageChatAddMembers *)typed).memberUserIds;
			int64_t actorId = TGServiceTypedSenderId(message.senderId);
			if (added.count == 1 && added[0].longLongValue == actorId)
				line = isChannel
					? TGStr_Notification_JoinedChannel(actor)
					: TGStr_Notification_JoinedChat(actor);
			else
				line = TGStr_Notification_Invited(actor, TGServiceUserList(context, added));
			break;
		}
		case TDMessageContentKindMessageChatDeleteMember: {
			int64_t goneId = ((TDMessageChatDeleteMember *)typed).userId;
			int64_t actorId = TGServiceTypedSenderId(message.senderId);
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
		case TDMessageContentKindMessageChatJoinByRequest:
			if (mine)
				line = isChannel
					? TGStr_Notification_JoinedChannelByRequestYou()
					: TGStr_Notification_JoinedGroupByRequestYou();
			else
				line = TGStr_Notification_JoinedGroupByRequest(actor);
			break;
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChatUpgradeFrom: {
			line = nil;
			break;
		}
		case TDMessageContentKindMessageChatOwnerLeft: {
			NSString *heir = TGServiceUserName(context, ((TDMessageChatOwnerLeft *)typed).tdNewOwnerUserId);
			line = TGStr_Notification_GroupCreatorChangePending(actor, heir);
			break;
		}
		case TDMessageContentKindMessageChatOwnerChanged: {
			line = TGStr_Notification_GroupCreatorChangeApplied(actor, TGServiceUserName(context, ((TDMessageChatOwnerChanged *)typed).tdNewOwnerUserId));
			break;
		}
		case TDMessageContentKindMessageChatHasProtectedContentToggled: {
			BOOL protectionOn = ((TDMessageChatHasProtectedContentToggled *)typed).tdNewHasProtectedContent;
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
			NSString *title = TGServiceTitleForChat(context, ((TDMessageChatAddedToCommunity *)typed).communityId);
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
		case TDMessageContentKindMessageChatRemovedFromCommunity:
			if (isChannel)
				line = TGStr_Notification_CommunityRemovedChannel();
			else
				line = mine
					? TGStr_Notification_CommunityRemovedGroupYou()
					: TGStr_Notification_CommunityRemovedGroup(actor);
			break;
		case TDMessageContentKindMessagePinMessage:
			line = TGStr_Message_PinnedGenericMessage(actor);
			break;
		case TDMessageContentKindMessageScreenshotTaken:
			if (isSecretChat && context.secretServiceText)
				line = context.secretServiceText(message);
			if (!TGFlattenLength(line))
				line = mine
					? TGStr_Notification_SecretChatMessageScreenshotSelf()
					: TGStr_Notification_SecretChatMessageScreenshot(actor);
			break;
		case TDMessageContentKindMessageChatSetTheme: {
			TDChatTheme *chatTheme = ((TDMessageChatSetTheme *)typed).theme;
			NSString *theme = [chatTheme isKindOfClass:TDChatThemeEmoji.class] ? ((TDChatThemeEmoji *)chatTheme).name : nil;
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
			break;
		}
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime: {
			if (isSecretChat && context.secretServiceText)
				line = context.secretServiceText(message);
			NSInteger seconds = ((TDMessageChatSetMessageAutoDeleteTime *)typed).messageAutoDeleteTime;
			int64_t fromUser = ((TDMessageChatSetMessageAutoDeleteTime *)typed).fromUserId;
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
			NSInteger boosts = ((TDMessageChatBoost *)typed).boostCount;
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
			NSString *length = TGServiceClockLength(((TDMessageVideoChatEnded *)typed).duration);
			if (isChannel)
				line = TGStr_Notification_LiveStreamEnded(length);
			else if (named)
				line = TGStr_Notification_VoiceChatEndedGroup(actor, length);
			else
				line = TGStr_Notification_VoiceChatEnded(length);
			break;
		}
		case TDMessageContentKindMessageVideoChatScheduled: {
			NSString *when = TGServiceDateWords(((TDMessageVideoChatScheduled *)typed).startDate);
			if (isChannel)
				line = TGStr_Notification_LiveStreamScheduled(when);
			else if (named)
				line = TGStr_Notification_VoiceChatScheduled(actor, when);
			else
				line = TGStr_Notification_VoiceChatScheduledChannel(when);
			break;
		}
		case TDMessageContentKindMessageInviteVideoChatParticipants: {
			NSArray<NSNumber *> *invited = ((TDMessageInviteVideoChatParticipants *)typed).userIds;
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
			line = ((TDMessageCustomServiceAction *)typed).text;
			break;
		}
		case TDMessageContentKindMessageGameScore: {
			NSInteger score = ((TDMessageGameScore *)typed).score;
			line = mine
				? TGStr_Notification_GameScoreYou((long)score)
				: TGStr_Notification_GameScore(actor, (long)score);
			break;
		}
		case TDMessageContentKindMessageManagedBotCreated: {
			line = TGStr_Notification_ManagedBotCreated(TGServiceUserName(context, ((TDMessageManagedBotCreated *)typed).botUserId));
			break;
		}
		case TDMessageContentKindMessagePaymentSuccessful: {
			TDMessagePaymentSuccessful *paid = (TDMessagePaymentSuccessful *)typed;
			NSString *amount = TGServiceAmount(paid.currency, paid.totalAmount);
			NSString *who = TGServiceTitleForChat(context, paid.invoiceChatId) ?: actor;
			line = TGStr_Notification_PaymentSentNoTitle(amount, who);
			break;
		}
		case TDMessageContentKindMessagePaymentSuccessfulBot: {
			TDMessagePaymentSuccessfulBot *paid = (TDMessagePaymentSuccessfulBot *)typed;
			line = TGStr_Notification_PaymentSentNoTitle(TGServiceAmount(paid.currency, paid.totalAmount), actor);
			break;
		}
		case TDMessageContentKindMessagePaymentRefunded: {
			TDMessagePaymentRefunded *refund = (TDMessagePaymentRefunded *)typed;
			line = TGStr_Notification_PaidMessageRefund(TGServiceUserName(context, TGServiceTypedSenderId(refund.ownerId)), TGServiceAmount(refund.currency, refund.totalAmount));
			break;
		}
		case TDMessageContentKindMessagePaidMessagesRefunded: {
			line = TGStr_Notification_PaidMessageRefund(actor, TGServiceStars(((TDMessagePaidMessagesRefunded *)typed).starCount));
			break;
		}
		case TDMessageContentKindMessagePaidMessagePriceChanged: {
			long long price = ((TDMessagePaidMessagePriceChanged *)typed).paidMessageStarCount;
			line = mine
				? TGStr_Notification_PaidMessagePriceChangedYou(TGServiceStars(price))
				: TGStr_Notification_PaidMessagePriceChanged(actor, TGServiceStars(price));
			break;
		}
		case TDMessageContentKindMessageDirectMessagePriceChanged:
			if (!((TDMessageDirectMessagePriceChanged *)typed).isEnabled)
				line = TGStr_Notification_ChannelMessageDisabled(actor);
			else {
				long long price = ((TDMessageDirectMessagePriceChanged *)typed).paidMessageStarCount;
				if (price > 0) {
					NSString *format = TGStr_Notification_ChannelMessagePriceChangedAndEnabledChannelMessage((NSInteger)price);
					line = [format stringByReplacingOccurrencesOfString:@"{name}"
															 withString:actor];
				} else
					line = TGStr_Notification_ChannelMessagePriceZeroChangedAndEnabledChannelMessage(actor);
			}
			break;
		case TDMessageContentKindMessageGiveawayCreated: {
			long long stars = ((TDMessageGiveawayCreated *)typed).starCount;
			if (stars > 0)
				line = isChannel
					? TGStr_Notification_GiveawayStartedStars(actor, [@(stars) stringValue])
					: TGStr_Notification_GiveawayStartedStarsGroup(actor, [@(stars) stringValue]);
			else
				line = isChannel
					? TGStr_Notification_GiveawayStarted(actor)
					: TGStr_Notification_GiveawayStartedGroup(actor);
			break;
		}
		case TDMessageContentKindMessageGiveawayCompleted: {
			NSInteger winners = ((TDMessageGiveawayCompleted *)typed).winnerCount;
			NSInteger unclaimed = ((TDMessageGiveawayCompleted *)typed).unclaimedPrizeCount;
			if (winners < 1)
				line = TGStr_Notification_GiveawayCompletedNoWinners();
			else if (unclaimed > 0)
				line = TGStr_Notification_GiveawayCompletedPartial(TGServiceCountedWord(winners, TGServiceCountedUnitWinner), (long)unclaimed);
			else
				line = TGStr_Notification_GiveawayCompletedAllClaimed(TGServiceCountedWord(winners, TGServiceCountedUnitWinner));
			break;
		}
		case TDMessageContentKindMessageProximityAlertTriggered: {
			TDMessageProximityAlertTriggered *proximity = (TDMessageProximityAlertTriggered *)typed;
			NSInteger metres = proximity.distance;
			NSString *span = metres >= 1000
				? [NSString stringWithFormat:@"%.1f km", metres / 1000.0]
				: [NSString stringWithFormat:@"%ld m", (long)metres];
			line = TGStr_Notification_ProximityReached(TGServiceUserName(context, TGServiceTypedSenderId(proximity.travelerId)), span, TGServiceUserName(context, TGServiceTypedSenderId(proximity.watcherId)));
			break;
		}
		case TDMessageContentKindMessageSuggestProfilePhoto: {
			line = TGStr_Notification_SuggestedProfilePhoto();
			break;
		}
		case TDMessageContentKindMessageSuggestBirthdate: {
			line = TGStr_Notification_SuggestBirthdate();
			break;
		}
		case TDMessageContentKindMessagePassportDataSent: {
			NSString *recipient = TGServiceTitleForChat(context, message.chatId) ?: actor;
			line = TGStr_Notification_PassportValuesSentMessage(recipient, TGServicePassportKinds(((TDMessagePassportDataSent *)typed).types));
			break;
		}
		case TDMessageContentKindMessagePassportDataReceived: {
			line = nil;
			break;
		}
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted: {
			NSString *option = contentKind == TDMessageContentKindMessagePollOptionAdded ? ((TDMessagePollOptionAdded *)typed).text.text : ((TDMessagePollOptionDeleted *)typed).text.text;
			BOOL added = contentKind == TDMessageContentKindMessagePollOptionAdded;
			if ([option isKindOfClass:NSString.class] && [option length])
				line = added
					? TGStr_Notification_PollAddedOption(actor, option)
					: TGStr_Notification_PollDeletedOption(actor, option);
			break;
		}
		case TDMessageContentKindMessageChecklistTasksDone: {
			NSInteger done = ((TDMessageChecklistTasksDone *)typed).markedAsDoneTaskIds.count;
			NSInteger undone = ((TDMessageChecklistTasksDone *)typed).markedAsNotDoneTaskIds.count;
			if (done)
				line = TGStr_Notification_TodoMultipleCompleted(actor, TGServiceCountedWord(done, TGServiceCountedUnitTask));
			else if (undone)
				line = TGStr_Notification_TodoMultipleIncompleted(actor, TGServiceCountedWord(undone, TGServiceCountedUnitTask));
			break;
		}
		case TDMessageContentKindMessageChecklistTasksAdded: {
			line = TGStr_Notification_ChecklistTasksAdded(actor, TGServiceCountedWord(((TDMessageChecklistTasksAdded *)typed).tasks.count, TGServiceCountedUnitTask));
			break;
		}
		case TDMessageContentKindMessageSuggestedPostApproved: {
			line = mine ? TGStr_Chat_PostApproval_Status_UserApproved()
						: TGStr_Chat_PostApproval_Status_AdminApproved();
			break;
		}
		case TDMessageContentKindMessageSuggestedPostDeclined: {
			NSString *declineComment = ((TDMessageSuggestedPostDeclined *)typed).comment;
			NSString *declineBase = mine ? TGStr_Chat_PostApproval_Status_UserRejected()
										 : TGStr_Chat_PostApproval_Status_AdminRejected();
			line = TGFlattenLength(declineComment)
				? [NSString stringWithFormat:@"%@\n%@", declineBase, declineComment]
				: declineBase;
			break;
		}
		case TDMessageContentKindMessageSuggestedPostApprovalFailed: {
			TDSuggestedPostPrice *failedPrice = ((TDMessageSuggestedPostApprovalFailed *)typed).price;
			NSString *failedAmount = [failedPrice isKindOfClass:TDSuggestedPostPriceStar.class]
				? TGServiceStars(((TDSuggestedPostPriceStar *)failedPrice).starCount)
				: [NSString stringWithFormat:@"%.2f TON", ((TDSuggestedPostPriceGram *)failedPrice).gramCentCount / 100.0];
			line = mine
				? TGStr_Chat_PostApproval_DetailStatus_UserApprovalFailed(failedAmount)
				: TGStr_Chat_PostApproval_DetailStatus_AdminApprovalFailed(failedAmount);
			break;
		}
		case TDMessageContentKindMessageSuggestedPostPaid: {
			NSString *channelName = TGServiceTitleForChat(context, message.chatId) ?: TGStr_ChatList_UnnamedChat();
			long long stars = ((TDMessageSuggestedPostPaid *)typed).starAmount.starCount;
			NSString *amount = stars > 0
				? TGServiceStars(stars)
				: [NSString stringWithFormat:@"%.2f TON", ((TDMessageSuggestedPostPaid *)typed).gramAmount / 1000000000.0];
			line = TGStr_Chat_PostApproval_DetailStatus_PostedPaid(channelName, amount);
			break;
		}
		case TDMessageContentKindMessageSuggestedPostRefunded: {
			if (((TDMessageSuggestedPostRefunded *)typed).reason.kind == TDSuggestedPostRefundReasonKindSuggestedPostRefundReasonPostDeleted)
				line = TGStr_Chat_PostApproval_DetailStatus_FailedDeleted();
			else
				line = TGStr_Chat_PostApproval_DetailStatus_PaymentRefunded();
			break;
		}
		case TDMessageContentKindUnknown: case TDMessageContentKindMessageAnimatedEmoji: case TDMessageContentKindMessageAnimation: case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBotWriteAccessAllowed: case TDMessageContentKindMessageCall: case TDMessageContentKindMessageChatJoinFromCommunity: case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageChecklist: case TDMessageContentKindMessageContact: case TDMessageContentKindMessageDice: case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageExpiredPhoto: case TDMessageContentKindMessageExpiredVideo: case TDMessageContentKindMessageExpiredVideoNote: case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageForumTopicCreated: case TDMessageContentKindMessageForumTopicEdited: case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled: case TDMessageContentKindMessageGame: case TDMessageContentKindMessageGift: case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium: case TDMessageContentKindMessageGiftedStars: case TDMessageContentKindMessageGiveaway: case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGiveawayWinners: case TDMessageContentKindMessageGroupCall: case TDMessageContentKindMessageInvoice: case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation: case TDMessageContentKindMessagePaidMedia: case TDMessageContentKindMessagePhoto: case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessagePremiumGiftCode: case TDMessageContentKindMessageRefundedUpgradedGift: case TDMessageContentKindMessageRichMessage: case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageSticker: case TDMessageContentKindMessageStory: case TDMessageContentKindMessageText: case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift: case TDMessageContentKindMessageUpgradedGiftPurchaseOffer: case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared: case TDMessageContentKindMessageVenue: case TDMessageContentKindMessageVideo: case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote: case TDMessageContentKindMessageWebAppDataReceived: case TDMessageContentKindMessageWebAppDataSent:
			break;
	}

	if (!TGFlattenLength(line)) {
		line = TGServiceSharedLine(typed, isChannel ? nil : actor);
		if (!TGFlattenLength(line))
			line = TGServiceTopicLine(typed, actor, named);
		if (!TGFlattenLength(line))
			line = TGServiceGiftLine(context, typed, actor, mine);
	}
	if (!TGFlattenLength(line))
		line = context.botServiceText ? context.botServiceText(message) : nil;
	if (!TGFlattenLength(line))
		return nil;

	return line;
}
