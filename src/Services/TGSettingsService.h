#import <Foundation/Foundation.h>
#import "TGClient.h"
#import "TGArchiveChatListSettings.h"
#import "TDAutosaveSettingsScope.h"

@class TDAddedProxy;
@class TDBackground;
@class TDChat;
@class TDError;
@class TDUser;
@class TDText;
@class TDOptionValue;
@class TDScopeNotificationSettings;
@class TGScopeNotificationDraft;
@class TDNetworkStatistics;
@class TDAutosaveSettings;
@class TDAutoDownloadSettings;
@class TDNetworkType;
@class TDScopeAutosaveSettings;

@interface TGSettingsService : NSObject

+ (NSDictionary *)me;

+ (TGConnectionState)connectionState;

+ (void)statusForUser:(int64_t)userId completion:(void (^)(NSString *status, TDError *error))completion;

+ (int64_t)savedMessagesChatId;

+ (NSNumber *)photoFileIdForUserId:(int64_t)userId;
+ (NSNumber *)photoFileIdForChatId:(int64_t)chatId;
+ (void)resolvePhotoFileIdForChatId:(int64_t)chatId
						 completion:(void (^)(NSNumber *fileId))completion;
+ (void)resolvePhotoFileIdForUserId:(int64_t)userId
						 completion:(void (^)(NSNumber *fileId, TDError *error))completion;

+ (NSArray *)chats;

+ (NSArray *)archivedChats;

+ (int)unreadBadgeCountInChats:(NSArray *)chats;

+ (int)totalUnreadBadgeCount;

+ (BOOL)isFrozen;

+ (BOOL)ageVerificationRequired;

+ (BOOL)hasPendingTermsOfServiceUpdate;

+ (void)chatWithUsername:(NSString *)username
			  completion:(void (^)(int64_t chatId, NSString *title))completion;

+ (void)setLanguage:(NSString *)packId;

+ (void)setAccountTtlDays:(NSInteger)days completion:(void (^)(TDError *error))completion;

+ (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *title, TDError *error))completion;

+ (void)archiveSettingsWithCompletion:(void (^)(NSDictionary *settings, TDError *error))completion;

+ (void)guessedCountryCodeWithCompletion:(void (^)(TDText *text, TDError *error))completion;

+ (void)preferredLanguageForCountry:(NSString *)countryCode
						 completion:(void (^)(TDText *text, TDError *error))completion;

+ (void)logOutWithCompletion:(void (^)(TDError *error))completion;

+ (void)clearLocalDatabaseWithCompletion:(void (^)(long long freed, TDError *error))completion;

+ (void)premiumStateWithCompletion:(void (^)(NSString *state, TDError *error))completion;

+ (void)setProfilePhotoAtPath:(NSString *)path completion:(void (^)(TDError *error))completion;

+ (void)languagePacksWithCompletion:(void (^)(NSArray *packs, NSString *current, BOOL failed))completion;

+ (void)synchronizeLanguagePack:(NSString *)packId;

+ (void)languagePackStrings:(NSString *)packId
					   keys:(NSArray *)keys
				 completion:(void (^)(NSDictionary *strings))completion;

+ (void)deleteLanguagePack:(NSString *)packId
				completion:(void (^)(BOOL deleted))completion;

+ (void)setOptionNamed:(NSString *)name value:(TDOptionValue *)value;

+ (void)optionNamed:(NSString *)name
		 completion:(void (^)(TDOptionValue *value, TDError *error))completion;

+ (NSString *)connectionStateTitleForState:(TGConnectionState)state;

+ (void)setDataSaverEnabled:(BOOL)enabled completion:(void (^)(TDError *error))completion;

+ (void)activeProxyWithCompletion:(void (^)(TDAddedProxy *proxy, TDError *error))completion;

+ (void)resetNetworkStatisticsWithCompletion:(void (^)(TDError *error))completion;

+ (void)networkUsageOnlyCurrent:(BOOL)onlyCurrent
					 completion:(void (^)(TDNetworkStatistics *statistics, TDError *error))completion;

+ (void)autosaveSettingsWithCompletion:(void (^)(TDAutosaveSettings *settings, TDError *error))completion;

+ (void)setAutosaveSettings:(TDScopeAutosaveSettings *)settings
				   forScope:(TDAutosaveSettingsScopeKind)scope
				 completion:(void (^)(TDError *error))completion;

+ (void)clearAutosaveExceptionsWithCompletion:(void (^)(TDError *error))completion;

+ (void)setAutoDownloadSettings:(TDAutoDownloadSettings *)settings
					 forNetwork:(TDNetworkType *)type
					 completion:(void (^)(TDError *error))completion;

+ (TDAutoDownloadSettings *)autoDownloadSettingsForNetwork:(TDNetworkType *)type;

+ (void)forgetAutoDownloadSettingsMirror;

+ (void)autoDownloadPresetNamed:(NSString *)name
					 completion:(void (^)(TDAutoDownloadSettings *settings, TDError *error))completion;

+ (void)applyAutoDownloadPresetNamed:(NSString *)name
						  toNetworks:(NSArray *)types
						  completion:(void (^)(TDError *error))completion;

+ (void)installedBackgroundsForDarkTheme:(BOOL)forDarkTheme
							  completion:(void (^)(NSArray<TDBackground *> *backgrounds, TDError *error))completion;

+ (void)setDefaultBackgroundId:(NSString *)backgroundId
					   blurred:(BOOL)blurred
						moving:(BOOL)moving
				  forDarkTheme:(BOOL)forDarkTheme
					completion:(void (^)(TDBackground *background, TDError *error))completion;

+ (void)setDefaultBackground:(TDBackground *)background
					 blurred:(BOOL)blurred
				forDarkTheme:(BOOL)forDarkTheme
				  completion:(void (^)(TDBackground *background, TDError *error))completion;

+ (void)setDefaultBackgroundColor:(NSInteger)color
					 forDarkTheme:(BOOL)forDarkTheme
					   completion:(void (^)(TDBackground *background, TDError *error))completion;

+ (void)setDefaultBackgroundGradientTop:(NSInteger)topColor
								 bottom:(NSInteger)bottomColor
							   rotation:(NSInteger)rotation
						   forDarkTheme:(BOOL)forDarkTheme
							 completion:(void (^)(TDBackground *background, TDError *error))completion;

+ (void)setDefaultBackgroundAtPath:(NSString *)path
						   blurred:(BOOL)blurred
					  forDarkTheme:(BOOL)forDarkTheme
						completion:(void (^)(TDBackground *background, TDError *error))completion;

+ (void)resetDefaultBackgroundForDarkTheme:(BOOL)forDarkTheme completion:(void (^)(TDError *error))completion;

+ (void)shareUrlForBackground:(TDBackground *)background
				   completion:(void (^)(NSString *url, TDError *error))completion;

+ (void)removeInstalledBackground:(TDBackground *)background completion:(void (^)(TDError *error))completion;

+ (void)resetInstalledBackgroundsWithCompletion:(void (^)(TDError *error))completion;

+ (void)hideArchiveAndMuteSuggestion;

+ (void)acceptArchiveAndMuteSuggestion;

+ (void)notificationSettingsForScope:(NSString *)scope
						  completion:(void (^)(TDScopeNotificationSettings *settings, TDError *error))completion;

+ (void)notificationExceptionsForScope:(NSString *)scope
						  compareSound:(BOOL)compareSound
							completion:(void (^)(NSArray *chats, TDError *error))completion;

+ (void)resetAllNotificationSettingsWithCompletion:(void (^)(TDError *error))completion;

+ (void)setReactionNotificationsSource:(NSString *)source
						pollVoteSource:(NSString *)pollVoteSource
						   showPreview:(BOOL)showPreview;

+ (void)setReactionNotificationsSource:(NSString *)source
						pollVoteSource:(NSString *)pollVoteSource
						   showPreview:(BOOL)showPreview
							completion:(void (^)(BOOL ok))completion;

+ (void)savedNotificationSoundsWithCompletion:(void (^)(NSArray *sounds, TDError *error))completion;

+ (void)removeSavedNotificationSound:(long long)soundId
						  completion:(void (^)(TDError *error))completion;

+ (void)archiveChatListSettingsWithCompletion:(void (^)(TDArchiveChatListSettings *settings, TDError *error))completion;

+ (void)setArchiveChatListFlag:(TGArchiveChatListFlag)flag
							on:(BOOL)on
						   completion:(void (^)(TDError *error))completion;

+ (void)resetNotificationSettingsForChat:(int64_t)chatId
							   completion:(void (^)(TDError *error))completion;

+ (void)updateScope:(NSString *)scope
			 edit:(void (^)(TGScopeNotificationDraft *draft))edit
		 completion:(void (^)(TDError *error))completion;

+ (void)storyNotificationExceptionsWithCompletion:(void (^)(NSArray *chats, TDError *error))completion;

+ (void)setChat:(int64_t)chatId storiesMuted:(BOOL)muted;

+ (NSInteger)notificationMuteForever;

+ (void)accentColorsForChat:(int64_t)chatId
				 completion:(void (^)(TDChat *chat))completion;

+ (void)myAccentColorsWithCompletion:(void (^)(TDUser *me))completion;

+ (NSNumber *)rgbForAccentColorId:(NSInteger)colorId;

+ (NSArray *)profileGradientForColorId:(NSInteger)colorId;

+ (NSArray *)pickableAccentColorIds;

+ (NSArray *)pickableProfileAccentColorIds;

+ (void)setMyAccentColorId:(NSInteger)colorId
	backgroundCustomEmojiId:(int64_t)customEmojiId
				 completion:(void (^)(BOOL ok))completion;

+ (void)setMyProfileAccentColorId:(NSInteger)colorId
		  backgroundCustomEmojiId:(int64_t)customEmojiId
					   completion:(void (^)(BOOL ok))completion;

+ (void)setChatAccentColorId:(NSInteger)colorId
	 backgroundCustomEmojiId:(int64_t)customEmojiId
					 forChat:(int64_t)chatId
				  completion:(void (^)(BOOL ok))completion;

+ (void)setChatProfileAccentColorId:(NSInteger)colorId
			backgroundCustomEmojiId:(int64_t)customEmojiId
							forChat:(int64_t)chatId
						 completion:(void (^)(BOOL ok))completion;

+ (NSString *)accentColorCatalogDidChangeNotificationName;

+ (BOOL)isPremiumAccount;

@end
