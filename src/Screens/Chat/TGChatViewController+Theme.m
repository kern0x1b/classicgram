#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+AppSettings.h"
#import "TDLib.h"
#import "TDError.h"
#import "TGTheme.h"
#import "TGHexColour.h"
#import "TGAppSettingsBackground.h"

static NSMutableDictionary *TGChatThemeSettingsCache(void) {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [[NSMutableDictionary alloc] init];
	return cache;
}

UIColor *TGActiveChatThemeBubbleMineColour(int64_t chatId) {
	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotation = 0;
	TDThemeSettings *settings = TGChatThemeSettingsCache()[@(chatId)];
	return TGASFillEnds(settings.outgoingMessageFill, &top, &bottom, &rotation) ? TGColourFromHex((unsigned int)top) : nil;
}

UIColor *TGActiveChatThemeAccentColour(int64_t chatId) {
	TDThemeSettings *settings = TGChatThemeSettingsCache()[@(chatId)];
	return settings ? TGColourFromHex((unsigned int)settings.accentColor) : nil;
}

void TGResetActiveChatThemeCachesForAccountSwitch(void) {
	[TGChatThemeSettingsCache() removeAllObjects];
}

@implementation TGChatViewController (Theme)

- (void)loadChatTheme {
	if (!self.chatId) {
		[TGChatThemeSettingsCache() removeObjectForKey:@(self.chatId)];
		self.chatThemeBackgroundRow = nil;
		self.chatThemeUnresolved = NO;
		return;
	}

	int64_t chatId = self.chatId;
	NSUInteger generation = ++self.chatThemeLoadGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] chatThemeSettingsForChat:chatId
									 completion:^(TDThemeSettings *settings, BOOL unresolved, TDError *error) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.chatThemeLoadGeneration != generation)
											 return;
										 if (settings)
											 TGChatThemeSettingsCache()[@(chatId)] = settings;
										 else
											 [TGChatThemeSettingsCache() removeObjectForKey:@(chatId)];
										 strongSelf.chatThemeUnresolved = unresolved;

										 TDBackground *backgroundRow = settings.background;
										 BOOL hadThemeBackground = strongSelf.chatThemeBackgroundRow != nil;
										 strongSelf.chatThemeBackgroundRow = backgroundRow;
										 if (backgroundRow) {
											 NSUInteger wallpaperGeneration = ++strongSelf.chatWallpaperLoadGeneration;
											 [strongSelf applyChatWallpaperRow:backgroundRow generation:wallpaperGeneration];
										 } else if (hadThemeBackground) {
											 [strongSelf loadChatWallpaper];
										 }

										 [strongSelf.table reloadData];
									 }];
}

- (void)chatThemeChanged:(NSNotification *)note {
	if (note.object && ![note.object isEqual:@(self.chatId)])
		return;
	[self loadChatTheme];
}

- (void)chatThemeCatalogChanged:(NSNotification *)note {
	if (!self.chatThemeUnresolved)
		return;
	[self loadChatTheme];
}

@end
