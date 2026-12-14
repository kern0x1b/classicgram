#import "TGAutoDownloadPresets.h"
#import "TGSettingsDefaults.h"
#import "TGSettingsService.h"
#import "TGStrings.h"
#import "TDAutoDownloadSettings.h"

static NSString *TGAutoDownloadPresetTitle(TGAutoDownloadPreset preset) {
	switch (preset) {
		case TGAutoDownloadPresetLow:
			return TGStr_AutoDownloadSettings_DataUsageLow();
		case TGAutoDownloadPresetHigh:
			return TGStr_AutoDownloadSettings_DataUsageHigh();
		case TGAutoDownloadPresetNone:
		case TGAutoDownloadPresetMedium:
			return TGStr_PhotoEditor_QualityMedium();
	}
	return TGStr_PhotoEditor_QualityMedium();
}

@implementation TGAutoDownloadPresets

+ (TGAutoDownloadPreset)presetForNetwork:(TDNetworkTypeKind)kind {
	NSDictionary *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsPresetDefaultsKey];
	if (![stored isKindOfClass:[NSDictionary class]])
		return TGAutoDownloadPresetNone;
	NSString *name = stored[TGAutoDownloadNetworkNameForKind(kind)];
	if (![name isKindOfClass:[NSString class]])
		return TGAutoDownloadPresetNone;
	return TGAutoDownloadPresetNamed(name);
}

+ (void)rememberPreset:(TGAutoDownloadPreset)preset forNetwork:(TDNetworkTypeKind)kind {
	NSDictionary *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsPresetDefaultsKey];
	NSMutableDictionary *next = [stored isKindOfClass:[NSDictionary class]]
		? [stored mutableCopy]
		: [NSMutableDictionary dictionary];
	NSString *key = TGAutoDownloadNetworkNameForKind(kind);
	NSString *name = TGAutoDownloadPresetName(preset);
	if (name)
		next[key] = name;
	else
		[next removeObjectForKey:key];
	[[NSUserDefaults standardUserDefaults] setObject:next
											  forKey:TGSettingsPresetDefaultsKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

+ (NSString *)detailForNetwork:(TDNetworkTypeKind)kind {
	TDAutoDownloadSettings *settings = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkType(kind)];
	if (!settings)
		return TGStr_AutoDownloadSettings_NotSet();
	if (!settings.isAutoDownloadEnabled)
		return TGStr_PrivacySettings_PasscodeOff();

	TGAutoDownloadPreset preset = [self presetForNetwork:kind];
	if (preset != TGAutoDownloadPresetNone)
		return TGAutoDownloadPresetTitle(preset);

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

+ (NSString *)titleForNetwork:(TDNetworkTypeKind)kind {
	switch (kind) {
		case TDNetworkTypeKindNetworkTypeWiFi:
			return TGStr_NetworkUsageSettings_Wifi();
		case TDNetworkTypeKindNetworkTypeMobile:
			return TGStr_NetworkUsageSettings_Cellular();
		case TDNetworkTypeKindNetworkTypeMobileRoaming:
			return TGStr_Settings_Roaming();
		case TDNetworkTypeKindNetworkTypeOther:
		case TDNetworkTypeKindNetworkTypeNone:
		case TDNetworkTypeKindUnknown:
			return nil;
	}
	return nil;
}

+ (NSArray *)networkKinds {
	static NSArray *kinds = nil;
	if (!kinds)
		kinds = @[ @(TDNetworkTypeKindNetworkTypeWiFi), @(TDNetworkTypeKindNetworkTypeMobile),
			@(TDNetworkTypeKindNetworkTypeMobileRoaming) ];
	return kinds;
}

+ (NSArray *)networkTypes {
	NSMutableArray *types = [NSMutableArray array];
	for (NSNumber *kind in [self networkKinds])
		[types addObject:TGAutoDownloadNetworkType((TDNetworkTypeKind)kind.integerValue)];
	return types;
}

+ (NSArray *)presets {
	static NSArray *presets = nil;
	if (!presets)
		presets = @[ @(TGAutoDownloadPresetLow), @(TGAutoDownloadPresetMedium), @(TGAutoDownloadPresetHigh) ];
	return presets;
}

@end
