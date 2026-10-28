#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

BOOL TGChatIsSavedMessages(int64_t chatId, int64_t savedMessagesChatId);
NSString * _Nullable TGSavedMessagesTagLookupKey(NSString * _Nullable emoji, int64_t customEmojiId);

NS_ASSUME_NONNULL_END
