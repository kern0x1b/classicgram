#import "TGClient.h"

@class TDError;
@class TDNewChatPrivacySettings;
@class TDReadDatePrivacySettings;
@class TDUpdateUnconfirmedSession;
@class TGBlockedSender;
@class TGPrivacyRule;
@class TDConnectedWebsite;
@class TDPasswordState;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (Privacy)

#pragma mark - privacy rules

+ (NSArray *)privacySettingNames;

+ (NSString *)titleForPrivacySetting:(NSString *)setting;

- (void)privacyRuleDetailed:(NSString *)setting
				 completion:(void (^ _Nullable)(TGPrivacyRule * _Nullable rule, TDError * _Nullable error))completion;

- (void)setPrivacyRule:(NSString *)setting
					to:(NSString *)value
		  allowedUsers:(NSArray<NSNumber *> *)allowedUserIds
	   restrictedUsers:(NSArray<NSNumber *> *)restrictedUserIds
		  allowedChats:(NSArray<NSNumber *> *)allowedChatIds
	   restrictedChats:(NSArray<NSNumber *> *)restrictedChatIds
			 allowBots:(BOOL)allowBots
		  restrictBots:(BOOL)restrictBots
	 allowPremiumUsers:(BOOL)allowPremiumUsers
			completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - read-date privacy

#pragma mark - who may start a chat

- (void)newChatPrivacySettingsWithCompletion:(void (^ _Nullable)(TDNewChatPrivacySettings * _Nullable settings, TDError * _Nullable error))completion;

- (void)setNewChatPrivacyAllowsUnknownUsers:(BOOL)allow
								 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setNewChatPrivacyStarCount:(long long)starCount
						 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - block list

- (void)setUser:(int64_t)userId
		blocked:(BOOL)blocked
	 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setSender:(int64_t)senderId
		   isChat:(BOOL)isChat
		  blocked:(BOOL)blocked
	   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)blockedSendersFromOffset:(NSInteger)offset
						   limit:(NSInteger)limit
					  completion:(void (^ _Nullable)(NSArray<TGBlockedSender *> *senders, NSInteger total, TDError * _Nullable error))completion;

#pragma mark - sessions

- (void)handleUpdateUnconfirmedSession:(TDUpdateUnconfirmedSession *)update;

#pragma mark - connected websites

- (void)connectedWebsitesWithCompletion:(void (^_Nullable)(NSArray<TDConnectedWebsite *> *websites, BOOL failed))completion;

#pragma mark - two-step verification

- (void)passwordStateWithCompletion:(void (^_Nullable)(TDPasswordState *_Nullable state))completion;

- (void)setPasswordWithOldPassword:(NSString *)oldPassword
					   newPassword:(NSString *)newPassword
							  hint:(NSString *)hint
					 recoveryEmail:(nullable NSString *)recoveryEmail
						completion:(void (^_Nullable)(TDPasswordState *_Nullable state))completion;

- (void)disablePasswordWithOldPassword:(NSString *)oldPassword
							completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)recoveryEmailWithPassword:(NSString *)password
					   completion:(void (^ _Nullable)(NSString *email, NSString *errorMessage))completion;

#pragma mark - forgotten password, at the login screen

- (void)requestPasswordRecoveryWithCompletion:(void (^ _Nullable)(NSString *emailPattern, NSInteger codeLength))completion;

- (void)resetPasswordWithCompletion:(void (^ _Nullable)(NSString *result, NSInteger date))completion;

#pragma mark - account

- (void)defaultAutoDeleteSecondsWithCompletion:(void (^ _Nullable)(NSInteger seconds, BOOL failed))completion;
#pragma mark - reporting

- (void)reportChat:(int64_t)chatId
		messageIds:(NSArray *)messageIds
		  optionId:(NSString *)optionId
			  text:(NSString *)text
		completion:(void (^ _Nullable)(NSDictionary *result))completion;

- (void)reportChatPhoto:(int64_t)chatId
				 fileId:(long long)fileId
				 reason:(NSString *)reason
				   text:(NSString *)text
			 completion:(void (^ _Nullable)(BOOL ok))completion;
#pragma mark - chat action bar

- (void)actionBarForChat:(int64_t)chatId
			  completion:(void (^ _Nullable)(NSDictionary *actionBar))completion;

@end

NS_ASSUME_NONNULL_END
