#import "TGAutoDownloadPresets.h"
#import "TGSettingsDefaults.h"
#import "TGSettingsService.h"
#import "TGStrings.h"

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
	NSDictionary *mirror = [TGSettingsService autoDownloadSettingsForNetworkType:kind];
	if (!mirror)
		return TGStr_AutoDownloadSettings_NotSet();
	if (![mirror[@"enabled"] boolValue])
		return TGStr_PrivacySettings_PasscodeOff();

	NSString *name = [self presetNameForNetwork:kind];
	if (name)
		return TGAutoDownloadPresetTitle(name);

	NSMutableArray *on = [NSMutableArray array];
	if ([mirror[@"maxPhotoSize"] longLongValue] > 0)
		[on addObject:TGStr_AutoDownloadSettings_Photos()];
	if ([mirror[@"maxVideoSize"] longLongValue] > 0)
		[on addObject:TGStr_AutoDownloadSettings_Videos()];
	if ([mirror[@"maxOtherSize"] longLongValue] > 0)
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
