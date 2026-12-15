#import <Foundation/Foundation.h>
#import "TDNotificationSettingsScope.h"

@class TDChat;
@class TDChatFolder;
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
void TGChatsSplitByList(NSArray<TDChat *> *chats, NSMutableArray<TDChat *> *main, NSMutableArray<TDChat *> *archived);

TDNotificationSettingsScopeKind TGChatNotificationScope(TDChat *chat);
BOOL TGChatIsMuted(TDChat *chat, long long scopeDefaultMuteFor);

NSNumber *_Nullable TGChatPhotoFileId(TDChat *chat, int64_t savedChatId);
NSString *_Nullable TGChatPhotoKey(TDChat *chat);
BOOL TGChatIsPublicServiceAnnouncement(TDChat *chat);
NSString *TGChatPublicServiceAnnouncementText(TDChat *chat);
NSString *TGChatDraftText(TDChat *chat);
NSString *_Nullable TGChatMinithumbnailBase64(TDChat *chat);
NSInteger TGChatUnreadContribution(TDChat *chat);
NSInteger TGChatUnreadBadgeCount(NSArray<TDChat *> *chats, BOOL countsChats, BOOL includesMuted,
	BOOL (^isMuted)(TDChat *chat));
BOOL TGChatFolderExclusionAllows(TDChatFolder *_Nullable folder, TDChat *_Nullable chat, BOOL muted);

NS_ASSUME_NONNULL_END
