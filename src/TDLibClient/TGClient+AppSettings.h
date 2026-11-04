#import "TGClient.h"

@class TDBackground;
@class TDError;
@class TDUpdateEmojiChatThemes;
@class TDUpdateWebBrowserSettings;
@class TDWebBrowserSettings;
@class TDThemeSettings;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (AppSettings)

#pragma mark - wallpapers

- (void)installedBackgroundsForDarkTheme:(BOOL)forDarkTheme
							  completion:(void (^ _Nullable)(NSArray<TDBackground *> *backgrounds, TDError *error))completion;

- (void)setDefaultBackgroundId:(NSString *)backgroundId
					   blurred:(BOOL)blurred
						moving:(BOOL)moving
				  forDarkTheme:(BOOL)forDarkTheme
					completion:(void (^ _Nullable)(TDBackground *background, TDError *error))completion;

- (void)setDefaultBackground:(TDBackground *)background
					 blurred:(BOOL)blurred
				forDarkTheme:(BOOL)forDarkTheme
				  completion:(void (^ _Nullable)(TDBackground *background, TDError *error))completion;

- (void)setDefaultBackgroundColor:(NSInteger)color
					 forDarkTheme:(BOOL)forDarkTheme
					   completion:(void (^ _Nullable)(TDBackground *background, TDError *error))completion;

- (void)setDefaultBackgroundGradientTop:(NSInteger)topColor
								 bottom:(NSInteger)bottomColor
							   rotation:(NSInteger)rotation
						   forDarkTheme:(BOOL)forDarkTheme
							 completion:(void (^ _Nullable)(TDBackground *background, TDError *error))completion;

- (void)setDefaultBackgroundAtPath:(NSString *)path
						   blurred:(BOOL)blurred
					  forDarkTheme:(BOOL)forDarkTheme
						completion:(void (^ _Nullable)(TDBackground *background, TDError *error))completion;

- (void)resetDefaultBackgroundForDarkTheme:(BOOL)forDarkTheme completion:(void (^ _Nullable)(TDError *error))completion;

- (void)shareUrlForBackground:(TDBackground *)background
				   completion:(void (^ _Nullable)(NSString *url, TDError *error))completion;

- (void)removeInstalledBackground:(TDBackground *)background completion:(void (^ _Nullable)(TDError *error))completion;
- (void)resetInstalledBackgroundsWithCompletion:(void (^ _Nullable)(TDError *error))completion;

#pragma mark - per-chat wallpaper

- (void)chatBackgroundForChat:(int64_t)chatId
				   completion:(void (^ _Nullable)(TDBackground *background, NSInteger darkThemeDimming, TDError *error))completion;

- (void)setChatBackground:(TDBackground *)background
				  blurred:(BOOL)blurred
				  forChat:(int64_t)chatId
			  onlyForSelf:(BOOL)onlyForSelf
			   completion:(void (^ _Nullable)(TDError *error, BOOL premiumRequired))completion;

- (void)setChatBackgroundAtPath:(NSString *)path
						blurred:(BOOL)blurred
						forChat:(int64_t)chatId
					onlyForSelf:(BOOL)onlyForSelf
					 completion:(void (^ _Nullable)(TDError *error, BOOL premiumRequired))completion;

- (void)resetChatBackgroundForChat:(int64_t)chatId
						completion:(void (^ _Nullable)(TDError *error))completion;

- (void)deleteChatBackgroundForChat:(int64_t)chatId
					restorePrevious:(BOOL)restorePrevious
						 completion:(void (^ _Nullable)(TDError *error))completion;

#pragma mark - per-chat theme

- (void)setChatThemeName:(NSString *)themeName
				 forChat:(int64_t)chatId
			  completion:(void (^ _Nullable)(TDError *error))completion;

- (NSArray<NSString *> *)emojiChatThemeNames;

- (void)chatThemeEmojiForChat:(int64_t)chatId
				   completion:(void (^ _Nullable)(NSString *emoji, TDError *error))completion;

- (void)chatThemeSettingsForChat:(int64_t)chatId
					  completion:(void (^ _Nullable)(TDThemeSettings *_Nullable settings, BOOL unresolved, TDError *_Nullable error))completion;

- (void)handleUpdateEmojiChatThemes:(TDUpdateEmojiChatThemes *)update;

#pragma mark - web browser settings

- (void)handleUpdateWebBrowserSettings:(TDUpdateWebBrowserSettings *)update;

- (TDWebBrowserSettings *)cachedWebBrowserSettings;

- (BOOL)shouldOpenExternallyForUrl:(NSString *)url;

- (void)changeWebBrowserSettingsOpenExternal:(BOOL)openExternal
						  displayCloseButton:(BOOL)displayCloseButton
								  completion:(void (^ _Nullable)(TDError *error))completion;

- (void)addWebBrowserSettingsExceptionForUrl:(NSString *)url
							  openExternally:(BOOL)openExternal
								  completion:(void (^ _Nullable)(TDError *error))completion;

- (void)removeWebBrowserSettingsExceptionForUrl:(NSString *)url
									 completion:(void (^ _Nullable)(TDError *error))completion;

- (void)removeAllWebBrowserSettingsExceptionsWithCompletion:(void (^ _Nullable)(TDError *error))completion;

#pragma mark - account switch

- (void)resetAppSettingsCachesForAccountSwitch;

#pragma mark - suggested actions

- (void)hideArchiveAndMuteSuggestion;

- (void)acceptArchiveAndMuteSuggestion;

@end

NS_ASSUME_NONNULL_END
