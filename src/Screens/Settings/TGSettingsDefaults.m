#import "TGSettingsDefaults.h"

NSString *const TGSettingsPresetDefaultsKey = @"TGAutoDownloadPresetNames";
NSString *const TGSettingsSavedPresetsKey = @"TGAutoDownloadPresetsBeforeSaver";
NSString *const TGSettingsSavedCustomSettingsKey = @"TGAutoDownloadCustomSettingsBeforeSaver";
NSString *const TGSettingsLessCallDataKey = @"TGUseLessDataForCalls";
NSString *const TGSettingsWallpaperBlurKey = @"TGWallpaperBlurred";

void TGSettingsResetAutoDownloadPresetCacheForAccountSwitch(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:TGSettingsPresetDefaultsKey];
	[defaults synchronize];
}

void TGSettingsResetDataSaverCacheForAccountSwitch(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:@"TGDataSaver"];
	[defaults removeObjectForKey:TGSettingsSavedPresetsKey];
	[defaults removeObjectForKey:TGSettingsSavedCustomSettingsKey];
	[defaults removeObjectForKey:TGSettingsLessCallDataKey];
	[defaults removeObjectForKey:TGSettingsWallpaperBlurKey];
	[defaults synchronize];
}
