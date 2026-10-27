#import "TGLocalization.h"
#import "TGSettingsViewControllerInternal.h"
#import "TGStrings.h"

@implementation TGSettingsViewController (Shape)

#pragma mark - account switch

+ (void)resetAutoDownloadPresetCacheForAccountSwitch {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:TGSettingsPresetDefaultsKey];
	[defaults synchronize];
}

#pragma mark - shape

+ (NSArray *)networkKinds {
	static NSArray *kinds = nil;
	if (!kinds)
		kinds = @[ @"wifi", @"mobile", @"roaming" ];
	return kinds;
}

+ (NSArray *)networkTitles {
	return @[ TGStr_NetworkUsageSettings_Wifi(),
		TGStr_NetworkUsageSettings_Cellular(),
		TGStr_Settings_Roaming() ];
}

+ (NSArray *)presetNames {
	static NSArray *names = nil;
	if (!names)
		names = @[ @"low", @"medium", @"high" ];
	return names;
}

@end
