#import "TGFlattenReactions.h"
#import "TGFlattenValues.h"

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
