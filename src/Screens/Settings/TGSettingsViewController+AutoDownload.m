#import "TGSettingsViewControllerInternal.h"

@implementation TGSettingsViewController (AutoDownload)

#pragma mark - account switch

+ (void)resetDataSaverCacheForAccountSwitch {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:@"TGDataSaver"];
	[defaults removeObjectForKey:TGSettingsSavedPresetsKey];
	[defaults removeObjectForKey:TGSettingsSavedCustomSettingsKey];
	[defaults removeObjectForKey:TGSettingsLessCallDataKey];
	[defaults removeObjectForKey:TGSettingsWallpaperBlurKey];
	[defaults synchronize];
}

@end
