#import "TGFlattenReactions.h"
#import "TGLocalization.h"
#import "TDReactionUnavailabilityReason.h"
#import "TDMessageSender.h"
#import "TGFlattenValues.h"

NSString *TGReactionUnavailability(NSDictionary *reason) {
	if (![reason isKindOfClass:NSDictionary.class])
		return @"";
	switch (TDReactionUnavailabilityReasonKindForTypeName(TGFlattenDictOf(reason)[@"@type"])) {
		case TDReactionUnavailabilityReasonKindReactionUnavailabilityReasonAnonymousAdministrator:
		case TDReactionUnavailabilityReasonKindReactionUnavailabilityReasonGuest:
		case TDReactionUnavailabilityReasonKindReactionUnavailabilityReasonRestricted:
			return TGL(@"Chat.SendReactionRestricted", @"You cannot send reactions in this chat.");
		case TDReactionUnavailabilityReasonKindUnknown:
			return @"";
	}
	return @"";
}

NSString *TGReactionChipSignature(NSArray *chips) {
	if (![chips isKindOfClass:NSArray.class])
		return @"";
	NSMutableString *sig = [NSMutableString string];
	for (NSDictionary *chip in TGFlattenCollectionOf(chips)) {
		if (![chip isKindOfClass:NSDictionary.class])
			continue;
		NSString *emoji = TGFlattenDictOf(chip)[@"emoji"];
		if (![emoji isKindOfClass:NSString.class])
			emoji = @"";
		[sig appendFormat:@"%@|%d|%d;", emoji,
			(int)TGFlattenInteger(TGFlattenDictOf(chip)[@"count"]),
			TGFlattenBool(TGFlattenDictOf(chip)[@"chosen"]) ? 1 : 0];
	}
	return sig;
}

int64_t TGReactionSenderId(NSDictionary *sender) {
	if (![sender isKindOfClass:NSDictionary.class])
		return 0;
	if (TDMessageSenderKindForTypeName(TGFlattenDictOf(sender)[@"@type"]) == TDMessageSenderKindMessageSenderChat)
		return TGFlattenLongLong(TGFlattenDictOf(sender)[@"chat_id"]);
	return TGFlattenLongLong(TGFlattenDictOf(sender)[@"user_id"]);
}

NSInteger TGReactionUserQuota(BOOL isPremium) {
	return isPremium ? 3 : 1;
}

BOOL TGReactionHasRoomForMore(NSInteger chosenByCurrentUser,
							  NSInteger totalDistinctOnMessage,
							  NSInteger chatMaxReactionCount,
							  BOOL isPremium) {
	if (chosenByCurrentUser >= TGReactionUserQuota(isPremium))
		return NO;
	NSInteger effectiveChatMax = chatMaxReactionCount > 0 ? chatMaxReactionCount : 1;
	return totalDistinctOnMessage < effectiveChatMax;
}

BOOL TGReactionTypeExistsOnMessage(NSString *emoji, NSArray *existingReactionTypes) {
	if (![emoji isKindOfClass:NSString.class] || TGFlattenLength(emoji) == 0)
		return NO;
	if (![existingReactionTypes isKindOfClass:NSArray.class])
		return NO;
	for (id candidate in TGFlattenCollectionOf(existingReactionTypes)) {
		if ([candidate isKindOfClass:NSString.class] && [TGFlattenStringOf(candidate) isEqualToString:emoji])
			return YES;
	}
	return NO;
}

BOOL TGChatIsSavedMessages(int64_t chatId, int64_t savedMessagesChatId) {
	return chatId != 0 && savedMessagesChatId != 0 && chatId == savedMessagesChatId;
}

NSString *TGSavedMessagesTagLookupKey(NSString *emoji, int64_t customEmojiId) {
	if (TGFlattenLength(emoji))
		return emoji;
	if (customEmojiId)
		return [NSString stringWithFormat:@"custom:%lld", customEmojiId];
	return nil;
}
