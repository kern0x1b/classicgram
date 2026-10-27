#import "TGAutoDownloadPresets.h"
#import "TGSettingsService.h"
#import "TGSettingsViewControllerInternal.h"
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

@end
