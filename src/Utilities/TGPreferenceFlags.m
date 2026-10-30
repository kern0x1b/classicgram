#import "TGPreferenceFlags.h"
#import "TGDevice.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *const TGPreferenceChatListLayoutChangedNotification =
	@"TGPreferenceChatListLayoutChanged";

static NSString *const TGPreferenceStoriesEnabledKey = @"TGStoriesEnabled";
static NSString *const TGPreferenceChatListLayoutKey = @"TGChatListLayout";
static NSString *const TGPreferenceVoicePlaybackRateKey = @"TGVoicePlaybackRate";

@implementation TGPreferenceFlags

+ (BOOL)storiesEnabled {
	NSNumber *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGPreferenceStoriesEnabledKey];
	if (![stored isKindOfClass:[NSNumber class]])
		return [TGDevice tier] >= TGDeviceTierLegacy;
	return [stored boolValue];
}

+ (void)setStoriesEnabled:(BOOL)enabled {
	[[NSUserDefaults standardUserDefaults] setObject:@(enabled)
											  forKey:TGPreferenceStoriesEnabledKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

+ (NSArray *)chatListLayouts {
	static NSArray *layouts = nil;
	if (!layouts)
		layouts = @[ @"a", @"b" ];
	return layouts;
}

+ (NSArray *)chatListLayoutTitles {
	static NSArray *titles = nil;
	if (!titles)
		titles = @[ TGStr_ChatList_LayoutChooserInTitle(),
			TGStr_ChatList_LayoutStripUnderTitle() ];
	return titles;
}

+ (NSString *)chatListLayout {
	NSString *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGPreferenceChatListLayoutKey];
	if ([stored isKindOfClass:[NSString class]] && [[TGPreferenceFlags chatListLayouts] containsObject:stored])
		return stored;
	return @"b";
}

+ (BOOL)chatListShowsFolderChooser {
	return [[TGPreferenceFlags chatListLayout]
		isEqualToString:[TGPreferenceFlags chatListLayouts][0]];
}

+ (NSString *)chatListLayoutTitle {
	NSUInteger index = [[TGPreferenceFlags chatListLayouts]
		indexOfObject:[TGPreferenceFlags chatListLayout]];
	if (index == NSNotFound)
		index = 1;
	return [TGPreferenceFlags chatListLayoutTitles][index];
}

+ (void)setChatListLayout:(NSString *)layout {
	if (![[TGPreferenceFlags chatListLayouts] containsObject:layout])
		return;
	[[NSUserDefaults standardUserDefaults] setObject:layout
											  forKey:TGPreferenceChatListLayoutKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGPreferenceChatListLayoutChangedNotification
					  object:nil];
}

+ (float)voicePlaybackRate {
	NSNumber *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGPreferenceVoicePlaybackRateKey];
	if (![stored isKindOfClass:[NSNumber class]])
		return 1.0f;
	float rate = [stored floatValue];
	return rate > 0.0f ? rate : 1.0f;
}

+ (void)setVoicePlaybackRate:(float)rate {
	[[NSUserDefaults standardUserDefaults] setFloat:rate forKey:TGPreferenceVoicePlaybackRateKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

@end
