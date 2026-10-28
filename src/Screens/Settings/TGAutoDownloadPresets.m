#import "TGAutoDownloadPresets.h"
#import "TGSettingsDefaults.h"
#import "TGSettingsService.h"
#import "TGStrings.h"
#import "TGAutoDownloadSettings.h"
#import "TDAutoDownloadSettings.h"

static NSString *TGAutoDownloadPresetTitle(NSString *name) {
	if ([name isEqualToString:@"low"])
		return TGStr_AutoDownloadSettings_DataUsageLow();
	if ([name isEqualToString:@"high"])
		return TGStr_AutoDownloadSettings_DataUsageHigh();
	return TGStr_PhotoEditor_QualityMedium();
}

@implementation TGAutoDownloadPresets

+ (NSString *)presetNameForNetwork:(NSString *)kind {
	NSDictionary *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsPresetDefaultsKey];
	if ([stored isKindOfClass:[NSDictionary class]] && [stored[kind] isKindOfClass:[NSString class]])
		return stored[kind];
	return nil;
}

+ (void)rememberPreset:(NSString *)name forNetwork:(NSString *)kind {
	NSDictionary *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsPresetDefaultsKey];
	NSMutableDictionary *next = [stored isKindOfClass:[NSDictionary class]]
		? [stored mutableCopy]
		: [NSMutableDictionary dictionary];
	if (name)
		next[kind] = name;
	else
		[next removeObjectForKey:kind];
	[[NSUserDefaults standardUserDefaults] setObject:next
											  forKey:TGSettingsPresetDefaultsKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

+ (NSString *)detailForNetwork:(NSString *)kind {
	TDAutoDownloadSettings *settings = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(kind)];
	if (!settings)
		return TGStr_AutoDownloadSettings_NotSet();
	if (!settings.isAutoDownloadEnabled)
		return TGStr_PrivacySettings_PasscodeOff();

	NSString *name = [self presetNameForNetwork:kind];
	if (name)
		return TGAutoDownloadPresetTitle(name);

	NSMutableArray *on = [NSMutableArray array];
	if (settings.maxPhotoFileSize > 0)
		[on addObject:TGStr_AutoDownloadSettings_Photos()];
	if (settings.maxVideoFileSize > 0)
		[on addObject:TGStr_AutoDownloadSettings_Videos()];
	if (settings.maxOtherFileSize > 0)
		[on addObject:TGStr_AutoDownloadSettings_Files()];
	if (!on.count)
		return TGStr_AutoDownloadSettings_Nothing();
	return [on componentsJoinedByString:@", "];
}

+ (NSArray *)networkKinds {
	static NSArray *kinds = nil;
	if (!kinds)
		kinds = @[ @"wifi", @"mobile", @"roaming" ];
	return kinds;
}

+ (NSArray *)networkTypes {
	NSMutableArray *types = [NSMutableArray array];
	for (NSString *kind in [self networkKinds])
		[types addObject:TGAutoDownloadNetworkTypeNamed(kind)];
	return types;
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
