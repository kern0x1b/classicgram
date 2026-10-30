#import "TGSettingsDefaults.h"
#import "TGPreferences.h"

NSString *const TGSettingsPresetDefaultsKey = @"TGAutoDownloadPresetNames";
NSString *const TGSettingsSavedPresetsKey = @"TGAutoDownloadPresetsBeforeSaver";
NSString *const TGSettingsSavedCustomSettingsKey = @"TGAutoDownloadCustomSettingsBeforeSaver";

void TGSettingsResetAutoDownloadPresetCacheForAccountSwitch(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:TGSettingsPresetDefaultsKey];
	[defaults synchronize];
}

void TGSettingsResetDataSaverCacheForAccountSwitch(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[TGPreferences setDataSaver:NO];
	[defaults removeObjectForKey:TGSettingsSavedPresetsKey];
	[defaults removeObjectForKey:TGSettingsSavedCustomSettingsKey];
	[TGPreferences setUseLessDataForCalls:NO];
	[TGPreferences setWallpaperBlurred:NO];
	[defaults synchronize];
}
