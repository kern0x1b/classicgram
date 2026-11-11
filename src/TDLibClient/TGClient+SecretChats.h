#import "TGClient.h"

@class TDChatType;
@class TDError;
@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGSecretChatStateDidChangeNotification;

@interface TGClient (SecretChats)

#pragma mark - lifecycle

- (void)openSecretChatId:(int)secretChatId
			  completion:(void (^ _Nullable)(int64_t chatId, TDError *_Nullable error))completion;

- (void)closeSecretChatForChat:(int64_t)chatId
				 deleteHistory:(BOOL)deleteHistory
					completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - state

- (BOOL)isSecretChat:(int64_t)chatId;

- (int)secretChatIdForChat:(int64_t)chatId;

- (NSNumber *_Nullable)knownSecretChatIdForChat:(int64_t)chatId;

- (void)rememberSecretChatType:(TDChatType *_Nullable)type chatId:(int64_t)chatId;

- (int64_t)secretChatUserIdForChat:(int64_t)chatId;

- (void)secretChatStatusForChat:(int64_t)chatId
					 completion:(void (^ _Nullable)(NSString *_Nullable status, TDError *_Nullable error))completion;

- (void)canSendInSecretChat:(int64_t)chatId
				 completion:(void (^ _Nullable)(BOOL canSend, TDError *_Nullable error))completion;

#pragma mark - encryption key

- (void)encryptionKeyGridForChat:(int64_t)chatId
					  completion:(void (^ _Nullable)(NSArray *_Nullable cells, TDError *_Nullable error))completion;

- (void)encryptionKeyHashForChat:(int64_t)chatId
					  completion:(void (^ _Nullable)(NSString *_Nullable base64, TDError *_Nullable error))completion;

#pragma mark - self-destruct timer

- (void)autoDeleteTimeForChat:(int64_t)chatId
				   completion:(void (^ _Nullable)(NSInteger seconds, TDError *_Nullable error))completion;

+ (NSArray *)autoDeleteLadder;

+ (NSString *)autoDeleteTitleForSeconds:(NSInteger)seconds;

- (void)defaultAutoDeleteTimeWithCompletion:(void (^ _Nullable)(NSInteger seconds, TDError *_Nullable error))completion;

- (void)setDefaultAutoDeleteTime:(NSInteger)seconds completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - sessions

#pragma mark - service messages

- (NSString *)secretServiceTextForMessage:(TDMessage *)message;

#pragma mark - account switch

- (void)resetSecretChatCachesForAccountSwitch;

- (void)tgSecretRemember:(NSDictionary *)chat;

@end

NS_ASSUME_NONNULL_END
