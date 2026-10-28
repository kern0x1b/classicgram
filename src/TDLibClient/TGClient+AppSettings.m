#import "TGClient+AppSettings.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGFlattenAppSettings.h"
#import "TGClient+Notifications.h"
#import "TDError.h"
#import "TDBackground.h"
#import "TDBackgrounds.h"
#import "TDBackgroundFillGradient.h"
#import "TDBackgroundFillSolid.h"
#import "TDBackgroundType.h"
#import "TDBackgroundTypeFill.h"
#import "TDBackgroundTypePattern.h"
#import "TDBackgroundTypeWallpaper.h"
#import "TDChat.h"
#import "TDChatBackground.h"
#import "TDChatTheme.h"
#import "TDChatThemeEmoji.h"
#import "TDChatThemeGift.h"
#import "TDChangeWebBrowserSettings.h"
#import "TDAddWebBrowserSettingsException.h"
#import "TDRemoveWebBrowserSettingsException.h"
#import "TDRemoveAllWebBrowserSettingsExceptions.h"
#import "TDWebBrowserSettings.h"
#import "TDWebDomainException.h"
#import "TDEmojiChatTheme.h"
#import "TDGiftChatTheme.h"
#import "TDThemeSettings.h"
#import "TDHttpUrl.h"
#import "TDInputBackground.h"
#import "TDInputBackgroundLocal.h"
#import "TDInputBackgroundRemote.h"
#import "TDInputChatTheme.h"
#import "TDInputChatThemeEmoji.h"
#import "TDInputFileLocal.h"
#import "TDUpdateEmojiChatThemes.h"
#import "TDUpdateWebBrowserSettings.h"
#import "TDSetDefaultBackground.h"
#import "TDDeleteDefaultBackground.h"
#import "TDGetBackgroundUrl.h"
#import "TDGetInstalledBackgrounds.h"
#import "TDRemoveInstalledBackground.h"
#import "TDResetInstalledBackgrounds.h"
#import "TDSetChatBackground.h"
#import "TDDeleteChatBackground.h"
#import "TDSetChatTheme.h"
#import "TDGetChat.h"
#import "TDHideSuggestedAction.h"
#import "TDSuggestedActionEnableArchiveAndMuteNewChats.h"
#import "TDOk.h"

static TDError *TGASFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static int64_t TGASIdentifier(id value) {
	if ([value isKindOfClass:NSString.class] || [value isKindOfClass:NSNumber.class])
		return [value longLongValue];
	return 0;
}

static BOOL TGASErrorNeedsPremium(TDError *error) {
	if (!error)
		return NO;
	return [error.message rangeOfString:@"PREMIUM" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

static NSMutableArray *TGASEmojiChatThemesCache(void) {
	static NSMutableArray *cache = nil;
	if (!cache)
		cache = [[NSMutableArray alloc] init];
	return cache;
}

@implementation TGClient (AppSettings)

#pragma mark - wallpapers

- (void)tgas_setDefaultBackground:(TDInputBackground *)background
							 type:(TDBackgroundType *)type
					 forDarkTheme:(BOOL)forDarkTheme
					   completion:(void (^)(NSDictionary *background, TDError *error))completion {
	[self sendFunction:[[TDSetDefaultBackground alloc] initWithBackground:background type:type forDarkTheme:forDarkTheme]
		typedCompletion:^(TDBackground *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGASBackgroundRow(result), nil);
		}];
}

- (void)installedBackgroundsForDarkTheme:(BOOL)forDarkTheme
							  completion:(void (^)(NSArray *backgrounds, TDError *error))completion {
	[self sendFunction:[[TDGetInstalledBackgrounds alloc] initWithForDarkTheme:forDarkTheme]
		typedCompletion:^(TDBackgrounds *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDBackground *background in result.backgrounds)
				[out addObject:TGASBackgroundRow(background)];
			completion(out, nil);
		}];
}

- (void)setDefaultBackgroundId:(NSString *)backgroundId
					   blurred:(BOOL)blurred
						moving:(BOOL)moving
				  forDarkTheme:(BOOL)forDarkTheme
					completion:(void (^)(NSDictionary *background, TDError *error))completion {
	int64_t identifier = TGASIdentifier(backgroundId);
	if (!identifier) {
		if (completion)
			completion(nil, TGASFailure(@"the background has no id"));
		return;
	}
	[self tgas_setDefaultBackground:[[TDInputBackgroundRemote alloc] initWithBackgroundId:identifier]
							   type:[[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred isMoving:moving]
					   forDarkTheme:forDarkTheme
						 completion:completion];
}

- (void)setDefaultBackgroundRow:(NSDictionary *)row
						blurred:(BOOL)blurred
				   forDarkTheme:(BOOL)forDarkTheme
					 completion:(void (^)(NSDictionary *background, TDError *error))completion {
	if (![row isKindOfClass:NSDictionary.class]) {
		if (completion)
			completion(nil, TGASFailure(@"the background row is missing"));
		return;
	}
	NSString *kind = [row[@"kind"] isKindOfClass:NSString.class] ? row[@"kind"] : @"wallpaper";

	if ([kind isEqualToString:@"fill"]) {
		[self tgas_setDefaultBackground:nil
								   type:[[TDBackgroundTypeFill alloc] initWithFill:TGASFillFromRow(row)]
						   forDarkTheme:forDarkTheme
							 completion:completion];
		return;
	}

	int64_t identifier = TGASIdentifier(row[@"id"]);
	if (!identifier) {
		if (completion)
			completion(nil, TGASFailure(@"the background has no id"));
		return;
	}
	TDInputBackgroundRemote *background = [[TDInputBackgroundRemote alloc] initWithBackgroundId:identifier];

	if ([kind isEqualToString:@"pattern"]) {
		NSInteger intensity = [row[@"intensity"] isKindOfClass:NSNumber.class]
			? [row[@"intensity"] integerValue]
			: 50;
		[self tgas_setDefaultBackground:background
								   type:[[TDBackgroundTypePattern alloc] initWithFill:TGASFillFromRow(row)
																			intensity:(int32_t)intensity
																		   isInverted:[row[@"isInverted"] boolValue]
																			 isMoving:[row[@"isMoving"] boolValue]]
						   forDarkTheme:forDarkTheme
							 completion:completion];
		return;
	}

	[self tgas_setDefaultBackground:background
							   type:[[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred
																				isMoving:[row[@"isMoving"] boolValue]]
					   forDarkTheme:forDarkTheme
						 completion:completion];
}

- (void)setDefaultBackgroundColor:(NSInteger)color
					 forDarkTheme:(BOOL)forDarkTheme
					   completion:(void (^)(NSDictionary *background, TDError *error))completion {
	TDBackgroundFillSolid *fill = [[TDBackgroundFillSolid alloc] initWithColor:(int32_t)color];
	[self tgas_setDefaultBackground:nil
							   type:[[TDBackgroundTypeFill alloc] initWithFill:fill]
					   forDarkTheme:forDarkTheme
						 completion:completion];
}

- (void)setDefaultBackgroundGradientTop:(NSInteger)topColor
								 bottom:(NSInteger)bottomColor
							   rotation:(NSInteger)rotation
						   forDarkTheme:(BOOL)forDarkTheme
							 completion:(void (^)(NSDictionary *background, TDError *error))completion {
	TDBackgroundFillGradient *fill = [[TDBackgroundFillGradient alloc] initWithTopColor:(int32_t)topColor
																			bottomColor:(int32_t)bottomColor
																		  rotationAngle:TGASNormalizedRotationAngle(rotation)];
	[self tgas_setDefaultBackground:nil
							   type:[[TDBackgroundTypeFill alloc] initWithFill:fill]
					   forDarkTheme:forDarkTheme
						 completion:completion];
}

- (void)setDefaultBackgroundAtPath:(NSString *)path
						   blurred:(BOOL)blurred
					  forDarkTheme:(BOOL)forDarkTheme
						completion:(void (^)(NSDictionary *background, TDError *error))completion {
	if (path.length == 0) {
		if (completion)
			completion(nil, TGASFailure(@"the background file path is empty"));
		return;
	}
	TDInputBackgroundLocal *background = [[TDInputBackgroundLocal alloc]
		initWithBackground:[[TDInputFileLocal alloc] initWithPath:path]];
	[self tgas_setDefaultBackground:background
							   type:[[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred isMoving:NO]
					   forDarkTheme:forDarkTheme
						 completion:completion];
}

- (void)resetDefaultBackgroundForDarkTheme:(BOOL)forDarkTheme completion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDDeleteDefaultBackground alloc] initWithForDarkTheme:forDarkTheme]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)shareUrlForBackgroundNamed:(NSString *)name
							  kind:(NSString *)kind
						completion:(void (^)(NSString *url, TDError *error))completion {
	if (name.length == 0) {
		if (completion)
			completion(nil, TGASFailure(@"the background has no name"));
		return;
	}
	[self sendFunction:[[TDGetBackgroundUrl alloc] initWithName:name type:TGASBackgroundTypeForKind(kind)]
		typedCompletion:^(TDHttpUrl *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(result.url, nil);
		}];
}

- (void)removeInstalledBackgroundId:(NSString *)backgroundId completion:(void (^)(TDError *error))completion {
	int64_t identifier = TGASIdentifier(backgroundId);
	if (!identifier) {
		if (completion)
			completion(TGASFailure(@"the background has no id"));
		return;
	}
	[self sendFunction:[[TDRemoveInstalledBackground alloc] initWithBackgroundId:identifier]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)resetInstalledBackgroundsWithCompletion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDResetInstalledBackgrounds alloc] init]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - web browser settings

static NSMutableDictionary *TGASWebBrowserSettingsCache(void) {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [[NSMutableDictionary alloc] initWithDictionary:@{
			@"openExternalBrowser" : @NO,
			@"displayCloseButton" : @NO,
			@"externalExceptions" : @[],
			@"inAppExceptions" : @[],
		}];
	return cache;
}

static NSString *TGASWebExceptionDomain(NSString *url) {
	NSString *host = [[NSURL URLWithString:url ?: @""] host].lowercaseString;
	return host.length ? host : (url.lowercaseString ?: @"");
}

static NSArray *TGASWebExceptionsWithoutDomain(NSArray *entries, NSString *domain) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:entries.count];
	for (NSDictionary *entry in entries) {
		NSString *entryDomain = [entry[@"domain"] lowercaseString];
		if (entryDomain.length && [entryDomain isEqualToString:domain])
			continue;
		[out addObject:entry];
	}
	return out;
}

static void TGASWebBrowserSettingsChanged(void) {
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGWebBrowserSettingsDidChangeNotification
					  object:nil];
}

- (void)handleUpdateWebBrowserSettings:(TDUpdateWebBrowserSettings *)update {
	TDWebBrowserSettings *settings = update.settings;
	NSMutableDictionary *cache = TGASWebBrowserSettingsCache();
	cache[@"openExternalBrowser"] = @(settings.openExternalBrowser);
	cache[@"displayCloseButton"] = @(settings.displayCloseButton);
	cache[@"externalExceptions"] = TGASWebDomainExceptions(settings.externalExceptions);
	cache[@"inAppExceptions"] = TGASWebDomainExceptions(settings.inAppExceptions);
	TGASWebBrowserSettingsChanged();
}

- (NSDictionary *)cachedWebBrowserSettings {
	return [TGASWebBrowserSettingsCache() copy];
}

- (BOOL)shouldOpenExternallyForUrl:(NSString *)url {
	NSString *host = [[NSURL URLWithString:url ?: @""] host].lowercaseString;
	if (!host.length)
		return YES;
	NSDictionary *settings = TGASWebBrowserSettingsCache();
	for (NSDictionary *entry in settings[@"inAppExceptions"]) {
		NSString *domain = [entry[@"domain"] lowercaseString];
		if (domain.length && ([host isEqualToString:domain] || [host hasSuffix:[@"." stringByAppendingString:domain]]))
			return NO;
	}
	for (NSDictionary *entry in settings[@"externalExceptions"]) {
		NSString *domain = [entry[@"domain"] lowercaseString];
		if (domain.length && ([host isEqualToString:domain] || [host hasSuffix:[@"." stringByAppendingString:domain]]))
			return YES;
	}
	return [settings[@"openExternalBrowser"] boolValue];
}

- (void)changeWebBrowserSettingsOpenExternal:(BOOL)openExternal
						  displayCloseButton:(BOOL)displayCloseButton
								  completion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDChangeWebBrowserSettings alloc] initWithOpenExternalBrowser:openExternal
																	displayCloseButton:displayCloseButton]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (!error) {
				NSMutableDictionary *cache = TGASWebBrowserSettingsCache();
				cache[@"openExternalBrowser"] = @(openExternal);
				cache[@"displayCloseButton"] = @(displayCloseButton);
				TGASWebBrowserSettingsChanged();
			}
			if (completion)
				completion(error);
		}];
}

- (void)addWebBrowserSettingsExceptionForUrl:(NSString *)url
							  openExternally:(BOOL)openExternal
								  completion:(void (^)(TDError *error))completion {
	if (!url.length) {
		if (completion)
			completion(TGASFailure(@"the web address is empty"));
		return;
	}
	[self sendFunction:[[TDAddWebBrowserSettingsException alloc] initWithOpenExternalBrowser:openExternal url:url]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (!error) {
				NSString *domain = TGASWebExceptionDomain(url);
				NSMutableDictionary *cache = TGASWebBrowserSettingsCache();
				NSArray *inApp = TGASWebExceptionsWithoutDomain(cache[@"inAppExceptions"], domain);
				NSArray *external = TGASWebExceptionsWithoutDomain(cache[@"externalExceptions"], domain);
				NSDictionary *entry = @{@"url" : url, @"domain" : domain, @"title" : @""};
				cache[@"inAppExceptions"] = openExternal ? inApp : [inApp arrayByAddingObject:entry];
				cache[@"externalExceptions"] = openExternal ? [external arrayByAddingObject:entry] : external;
				TGASWebBrowserSettingsChanged();
			}
			if (completion)
				completion(error);
		}];
}

- (void)removeWebBrowserSettingsExceptionForUrl:(NSString *)url
									 completion:(void (^)(TDError *error))completion {
	if (!url.length) {
		if (completion)
			completion(TGASFailure(@"the web address is empty"));
		return;
	}
	[self sendFunction:[[TDRemoveWebBrowserSettingsException alloc] initWithUrl:url]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (!error) {
				NSString *domain = TGASWebExceptionDomain(url);
				NSMutableDictionary *cache = TGASWebBrowserSettingsCache();
				cache[@"inAppExceptions"] = TGASWebExceptionsWithoutDomain(cache[@"inAppExceptions"], domain);
				cache[@"externalExceptions"] = TGASWebExceptionsWithoutDomain(cache[@"externalExceptions"], domain);
				TGASWebBrowserSettingsChanged();
			}
			if (completion)
				completion(error);
		}];
}

- (void)removeAllWebBrowserSettingsExceptionsWithCompletion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDRemoveAllWebBrowserSettingsExceptions alloc] init]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (!error) {
				NSMutableDictionary *cache = TGASWebBrowserSettingsCache();
				cache[@"inAppExceptions"] = @[];
				cache[@"externalExceptions"] = @[];
				TGASWebBrowserSettingsChanged();
			}
			if (completion)
				completion(error);
		}];
}

#pragma mark - account switch

- (void)resetAppSettingsCachesForAccountSwitch {
	NSMutableDictionary *cache = TGASWebBrowserSettingsCache();
	[cache removeAllObjects];
	[cache addEntriesFromDictionary:@{
		@"openExternalBrowser" : @NO,
		@"displayCloseButton" : @NO,
		@"externalExceptions" : @[],
		@"inAppExceptions" : @[],
	}];
	[TGASEmojiChatThemesCache() removeAllObjects];
}

#pragma mark - per-chat wallpaper

- (void)chatBackgroundRowForChat:(int64_t)chatId
					  completion:(void (^)(NSDictionary *row, NSInteger darkThemeDimming, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			TDChatBackground *chatBackground = chat.background;
			completion(TGASBackgroundRow(chatBackground.background), chatBackground.darkThemeDimming, nil);
		}];
}

- (void)setChatBackgroundRow:(NSDictionary *)row
					 blurred:(BOOL)blurred
					 forChat:(int64_t)chatId
				 onlyForSelf:(BOOL)onlyForSelf
				  completion:(void (^)(TDError *error, BOOL premiumRequired))completion {
	if (![row isKindOfClass:NSDictionary.class]) {
		if (completion)
			completion(TGASFailure(@"the background row is missing"), NO);
		return;
	}
	NSString *kind = [row[@"kind"] isKindOfClass:NSString.class] ? row[@"kind"] : @"wallpaper";
	TDInputBackground *background = nil;
	TDBackgroundType *type = nil;

	if ([kind isEqualToString:@"fill"]) {
		type = [[TDBackgroundTypeFill alloc] initWithFill:TGASFillFromRow(row)];
	} else {
		int64_t identifier = TGASIdentifier(row[@"id"]);
		if (!identifier) {
			if (completion)
				completion(TGASFailure(@"the background has no id"), NO);
			return;
		}
		background = [[TDInputBackgroundRemote alloc] initWithBackgroundId:identifier];
		if ([kind isEqualToString:@"pattern"]) {
			NSInteger intensity = [row[@"intensity"] isKindOfClass:NSNumber.class]
				? [row[@"intensity"] integerValue]
				: 50;
			type = [[TDBackgroundTypePattern alloc] initWithFill:TGASFillFromRow(row)
													   intensity:(int32_t)intensity
													  isInverted:[row[@"isInverted"] boolValue]
														isMoving:[row[@"isMoving"] boolValue]];
		} else {
			type = [[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred
															   isMoving:[row[@"isMoving"] boolValue]];
		}
	}

	[self sendFunction:[[TDSetChatBackground alloc] initWithChatId:chatId
														 background:background
															   type:type
												   darkThemeDimming:50
														onlyForSelf:onlyForSelf]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error, TGASErrorNeedsPremium(error));
		}];
}

- (void)setChatBackgroundAtPath:(NSString *)path
						blurred:(BOOL)blurred
						forChat:(int64_t)chatId
					onlyForSelf:(BOOL)onlyForSelf
					 completion:(void (^)(TDError *error, BOOL premiumRequired))completion {
	if (path.length == 0) {
		if (completion)
			completion(TGASFailure(@"the background file path is empty"), NO);
		return;
	}
	TDInputBackgroundLocal *background = [[TDInputBackgroundLocal alloc]
		initWithBackground:[[TDInputFileLocal alloc] initWithPath:path]];
	[self sendFunction:[[TDSetChatBackground alloc] initWithChatId:chatId
														 background:background
															   type:[[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred isMoving:NO]
												   darkThemeDimming:50
														onlyForSelf:onlyForSelf]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error, TGASErrorNeedsPremium(error));
		}];
}

- (void)resetChatBackgroundForChat:(int64_t)chatId
						completion:(void (^)(TDError *error))completion {
	[self deleteChatBackgroundForChat:chatId restorePrevious:NO completion:completion];
}

- (void)deleteChatBackgroundForChat:(int64_t)chatId
					restorePrevious:(BOOL)restorePrevious
						 completion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDDeleteChatBackground alloc] initWithChatId:chatId restorePrevious:restorePrevious]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - per-chat theme

- (void)chatThemeEmojiForChat:(int64_t)chatId
				   completion:(void (^)(NSString *emoji, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSString *name = chat.theme.kind == TDChatThemeKindChatThemeEmoji ? ((TDChatThemeEmoji *)chat.theme).name : nil;
			completion(name.length ? name : nil, nil);
		}];
}

- (void)chatThemeColoursForChat:(int64_t)chatId
					 completion:(void (^)(NSDictionary *colours, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			TDThemeSettings *settings = nil;
			BOOL hasUnresolvedThemeName = NO;
			switch (chat.theme.kind) {
				case TDChatThemeKindChatThemeEmoji: {
					NSString *name = ((TDChatThemeEmoji *)chat.theme).name;
					for (TDEmojiChatTheme *catalogTheme in TGASEmojiChatThemesCache()) {
						if ([catalogTheme.name isEqualToString:name]) {
							settings = catalogTheme.lightSettings;
							break;
						}
					}
					hasUnresolvedThemeName = name.length > 0 && !settings;
					break;
				}
				case TDChatThemeKindChatThemeGift:
					settings = ((TDChatThemeGift *)chat.theme).giftTheme.lightSettings;
					break;
				default:
					break;
			}
			NSDictionary *colours = TGASThemeColoursFromSettings(settings);
			NSDictionary *backgroundRow = TGASBackgroundRow(settings.background);
			NSMutableDictionary *combined = colours ? [colours mutableCopy] : [NSMutableDictionary dictionary];
			if (backgroundRow)
				combined[@"backgroundRow"] = backgroundRow;
			if (hasUnresolvedThemeName)
				combined[@"unresolved"] = @YES;
			completion(combined.count > 0 ? combined : nil, nil);
		}];
}

- (void)setChatThemeName:(NSString *)themeName
				 forChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion {
	TDInputChatTheme *theme = themeName.length ? [[TDInputChatThemeEmoji alloc] initWithName:themeName] : nil;
	[self sendFunction:[[TDSetChatTheme alloc] initWithChatId:chatId theme:theme]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (NSArray *)emojiChatThemeRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDEmojiChatTheme *theme in TGASEmojiChatThemesCache()) {
		if (!theme.name.length)
			continue;
		NSMutableDictionary *row = [NSMutableDictionary dictionary];
		row[@"name"] = theme.name;
		NSDictionary *backgroundRow = TGASBackgroundRow(theme.lightSettings.background);
		if (backgroundRow)
			row[@"backgroundRow"] = backgroundRow;
		NSDictionary *colours = TGASThemeColoursFromSettings(theme.lightSettings);
		if (colours)
			[row addEntriesFromDictionary:colours];
		[rows addObject:row];
	}
	return rows;
}

- (void)handleUpdateEmojiChatThemes:(TDUpdateEmojiChatThemes *)update {
	NSMutableArray *cache = TGASEmojiChatThemesCache();
	[cache removeAllObjects];
	[cache addObjectsFromArray:update.chatThemes];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGChatAppearanceCatalogDidChangeNotification
					  object:nil];
}

#pragma mark - suggested actions

- (void)hideArchiveAndMuteSuggestion {
	[self sendFunction:[[TDHideSuggestedAction alloc]
						   initWithAction:[[TDSuggestedActionEnableArchiveAndMuteNewChats alloc] init]]
		typedCompletion:nil];
}

- (void)acceptArchiveAndMuteSuggestion {
	__weak TGClient *weakSelf = self;
	[self setArchiveChatListFlag:TGArchiveChatListFlagUnknownSenders on:YES completion:^(TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		[strongSelf hideArchiveAndMuteSuggestion];
	}];
}

@end
