#import "TGClient.h"

@class TDChatType;
@class TDError;
@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGSecretChatStateDidChangeNotification;

@interface TGClient (SecretChats)

#pragma mark - state

- (BOOL)isSecretChat:(int64_t)chatId;

- (int)secretChatIdForChat:(int64_t)chatId;

- (NSNumber *_Nullable)knownSecretChatIdForChat:(int64_t)chatId;

- (void)rememberSecretChatType:(TDChatType *_Nullable)type chatId:(int64_t)chatId;

- (int64_t)secretChatUserIdForChat:(int64_t)chatId;

- (void)secretChatStatusForChat:(int64_t)chatId
					 completion:(void (^ _Nullable)(NSString *_Nullable status, TDError *_Nullable error))completion;

#pragma mark - self-destruct timer

+ (NSArray *)autoDeleteLadder;

+ (NSString *)autoDeleteTitleForSeconds:(NSInteger)seconds;

#pragma mark - sessions

#pragma mark - service messages

- (NSString *)secretServiceTextForMessage:(TDMessage *)message;

#pragma mark - account switch

- (void)resetSecretChatCachesForAccountSwitch;

- (void)tgSecretRemember:(NSDictionary *)chat;

@end

NS_ASSUME_NONNULL_END
