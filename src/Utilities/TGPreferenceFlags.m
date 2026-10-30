#import "TGPreferenceFlags.h"
#import "TGDevice.h"
#import "TGLocalization.h"
#import "TGPreferenceFaultNotice.h"
#import "TGPreferences.h"
#import "TGStrings.h"

NSString *const TGPreferenceChatListLayoutChangedNotification =
	@"TGPreferenceChatListLayoutChanged";

static NSString *const TGPreferenceStoriesEnabledKey = @"TGStoriesEnabled";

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
	NSError *error = nil;
	NSString *layout = [TGPreferences chatListLayoutWithError:&error];
	if (!error)
		return layout;
	if ([TGPreferences resetChatListLayoutAfterFault:error])
		[TGPreferenceFaultNotice reportResetOfSetting:TGStr_Settings_ChatList()];
	return [TGPreferences chatListLayoutWithError:NULL];
}

+ (BOOL)chatListShowsFolderChooser {
	return [[TGPreferenceFlags chatListLayout]
		isEqualToString:[TGPreferenceFlags chatListLayouts][0]];
}

+ (NSString *)chatListLayoutTitle {
	NSUInteger index = [[TGPreferenceFlags chatListLayouts]
		indexOfObject:[TGPreferenceFlags chatListLayout]];
	if (index == NSNotFound)
		return nil;
	return [TGPreferenceFlags chatListLayoutTitles][index];
}

+ (void)setChatListLayout:(NSString *)layout {
	[TGPreferences setChatListLayout:layout];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGPreferenceChatListLayoutChangedNotification
					  object:nil];
}

+ (float)voicePlaybackRate {
	NSError *error = nil;
	double rate = [TGPreferences voicePlaybackRateWithError:&error];
	if (!error)
		return (float)rate;
	if ([TGPreferences resetVoicePlaybackRateAfterFault:error])
		[TGPreferenceFaultNotice reportResetOfSetting:TGStr_Music_PlaybackSpeed()];
	return (float)[TGPreferences voicePlaybackRateWithError:NULL];
}

+ (void)setVoicePlaybackRate:(float)rate {
	[TGPreferences setVoicePlaybackRate:rate];
}

@end
