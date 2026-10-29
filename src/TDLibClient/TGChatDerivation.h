#import <Foundation/Foundation.h>

@class TDChat;
@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

BOOL TGChatIsPrivate(TDChat *chat);
BOOL TGChatIsSecret(TDChat *chat);
BOOL TGChatIsChannel(TDChat *chat);
BOOL TGChatIsGroup(TDChat *chat);
int64_t TGChatSupergroupId(TDChat *chat);
int64_t TGChatBasicGroupId(TDChat *chat);
BOOL TGChatIsSavedMessages(TDChat *chat, int64_t savedChatId);
NSString *TGChatTitle(TDChat *chat, int64_t savedChatId);

int64_t TGChatMainListOrder(TDChat *chat);
int64_t TGChatArchiveListOrder(TDChat *chat);
BOOL TGChatIsPinnedInMain(TDChat *chat);
BOOL TGChatIsPinnedInArchive(TDChat *chat);

NSString *TGChatNotificationScope(TDChat *chat);
BOOL TGChatIsMuted(TDChat *chat, long long scopeDefaultMuteFor);

NSNumber *_Nullable TGChatPhotoFileId(TDChat *chat, int64_t savedChatId);
NSString *_Nullable TGChatPhotoKey(TDChat *chat);
NSString *TGChatDraftText(TDChat *chat);

NS_ASSUME_NONNULL_END
