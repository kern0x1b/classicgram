#import "TGClient.h"
#import "TGArchiveChatListSettings.h"

NS_ASSUME_NONNULL_BEGIN

@class TDError;
@class TDArchiveChatListSettings;
@class TDScopeNotificationSettings;
@class TGChatNotificationDraft;
@class TGScopeNotificationDraft;
@class TGReactionNotificationDraft;
@class TDUpdateReactionNotificationSettings;
@class TDNotificationSound;

extern const NSInteger kNotificationMuteForever;

extern NSString *const TGScopeNotificationSettingsDidChangeNotification;

extern NSString *const TGNotificationUpdateNotification;
extern NSString *const TGServiceNotificationDidArriveNotification;

@interface TGClient (Notifications)

#pragma mark - scope settings

- (void)notificationSettingsForScope:(NSString *)scope
						  completion:(void (^ _Nullable)(TDScopeNotificationSettings * _Nullable settings,
							  TDError * _Nullable error))completion;

- (void)updateScope:(NSString *)scope
			 edit:(void (^)(TGScopeNotificationDraft *draft))edit
		 completion:(nullable void (^)(TDError * _Nullable error))completion;

#pragma mark - per-chat settings

- (void)notificationSettingsForChat:(int64_t)chatId
						 completion:(void (^ _Nullable)(TGChatNotificationDraft * _Nullable draft,
							 TDError * _Nullable error))completion;

- (void)setChat:(int64_t)chatId
	muteForSeconds:(NSInteger)seconds
		completion:(nullable void (^)(TDError * _Nullable error))completion;

- (void)updateChat:(int64_t)chatId
			  edit:(void (^)(TGChatNotificationDraft *draft))edit
		completion:(nullable void (^)(TDError * _Nullable error))completion;

- (void)resetNotificationSettingsForChat:(int64_t)chatId;

- (void)resetNotificationSettingsForChat:(int64_t)chatId
							   completion:(nullable void (^)(TDError * _Nullable error))completion;

#pragma mark - exceptions

- (void)notificationExceptionsForScope:(NSString *)scope
						  compareSound:(BOOL)compareSound
							completion:(void (^ _Nullable)(NSArray *chats, TDError * _Nullable error))completion;

- (void)clearNotificationExceptionsForScope:(NSString *)scope
								 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)resetAllNotificationSettingsWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - reactions

extern NSString *const TGReactionNotificationMessageSourceKey;
extern NSString *const TGReactionNotificationStorySourceKey;
extern NSString *const TGReactionNotificationPollVoteSourceKey;
extern NSString *const TGReactionNotificationPreviewKey;
extern NSString *const TGReactionNotificationSoundIdKey;

- (TGReactionNotificationDraft *)reactionNotificationSettings;

- (void)updateReactionNotificationSettings:(void (^)(TGReactionNotificationDraft *draft))edit
								completion:(nullable void (^)(TDError *error))completion;

- (void)applyReactionNotificationSettingsUpdate:(TDUpdateReactionNotificationSettings *)update;

#pragma mark - sounds

- (void)savedNotificationSoundsWithCompletion:(void (^ _Nullable)(NSArray *sounds, TDError * _Nullable error))completion;

- (void)addSavedNotificationSoundAtPath:(NSString *)path
							 completion:(void (^ _Nullable)(TDNotificationSound * _Nullable sound, TDError * _Nullable error))completion;

- (void)removeSavedNotificationSound:(long long)soundId
						  completion:(nullable void (^)(TDError *error))completion;

#pragma mark - archive settings

- (void)archiveChatListSettingsWithCompletion:(void (^ _Nullable)(TDArchiveChatListSettings *settings, TDError * _Nullable error))completion;

- (void)setArchiveChatListFlag:(TGArchiveChatListFlag)flag
						   on:(BOOL)on
							completion:(nullable void (^)(TDError *error))completion;

#pragma mark - local alerts

- (void)removeNotificationGroup:(NSInteger)groupId
			 upToNotificationId:(NSInteger)maxNotificationId;

- (NSString *)previewTextForPushContent:(NSDictionary *)content actorName:(NSString *)actorName;

- (NSString *)previewTextForMessageContent:(NSDictionary *)content actorName:(NSString *)actorName;

- (NSString *)titleForChatId:(int64_t)chatId;

- (NSDictionary *)alertForNotification:(NSDictionary *)notification
							  chatName:(NSString *)chatName;

@end

NS_ASSUME_NONNULL_END
