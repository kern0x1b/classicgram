#import "TGClient.h"

@class TDChat;
@class TDError;
@class TDUpdateScopeNotificationSettings;
@class TDUser;
@class TGPeerBadges;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGUserNameLookupState) {
	TGUserNameLookupPending = 1,
	TGUserNameLookupResolved,
	TGUserNameLookupUnresolved
};

@interface TGClient (ChatState)

- (void)accountTtlWithCompletion:(void (^_Nullable)(BOOL ok, NSInteger days))completion;
- (void)setLanguage:(NSString *)packId;
- (void)chatWithUsername:(NSString *)username
			  completion:(void (^_Nullable)(int64_t, NSString *))completion;
- (void)setChat:(int64_t)chatId muted:(BOOL)muted;
- (NSNumber *)photoFileIdForChat:(int64_t)chatId;
- (void)photoFileIdForChat:(int64_t)chatId completion:(void (^_Nullable)(NSNumber *))completion;
- (nullable TDChat *)chatInfoForId:(int64_t)chatId;
- (BOOL)cachedPremiumForChatId:(int64_t)chatId;
- (nullable TGPeerBadges *)cachedCredibilityForChatId:(int64_t)chatId;
- (void)messageCountInChat:(int64_t)chatId filter:(NSString *)filter
				completion:(void (^_Nullable)(NSInteger))completion;
- (NSString *)nameForUserId:(int64_t)userId;
- (NSString *)usernameForUserId:(int64_t)userId;
- (void)memberCountForChat:(int64_t)chatId completion:(void (^_Nullable)(NSInteger count))completion;
- (void)resolveMemberCountForChat:(int64_t)chatId
					   completion:(void (^_Nullable)(NSInteger count))completion;
- (void)ensureUserName:(int64_t)userId completion:(void (^_Nullable)(void))completion;
- (void)ensureUserNameForChatList:(int64_t)userId;
- (long long)lastReadOutgoingMessageInChat:(int64_t)chatId;
- (long long)lastReadIncomingMessageInChat:(int64_t)chatId;
- (long long)lastMessageIdInChat:(int64_t)chatId;
- (NSInteger)unreadCountInChat:(int64_t)chatId;
- (int32_t)activeVideoChatGroupCallIdForChat:(int64_t)chatId;
- (BOOL)videoChatHasParticipantsForChat:(int64_t)chatId;
- (void)refreshOutgoingReadStateForChat:(int64_t)chatId
							 completion:(void (^_Nullable)(long long lastReadId))completion;
- (BOOL)effectiveMutedForChat:(TDChat *)chat;
- (void)storeScopeDefaultMuteFor:(NSNumber *)muteFor forScope:(NSString *)scope;
- (void)loadNotificationScopeDefaults;
- (void)applyScopeNotificationSettingsUpdate:(TDUpdateScopeNotificationSettings *)update;

@end

NS_ASSUME_NONNULL_END
