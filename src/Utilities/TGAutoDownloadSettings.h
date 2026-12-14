#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

#import "TDNetworkType.h"

@class TDAutoDownloadSettings;
@class TDAutoDownloadSettingsPresets;
@class TDError;

NSString *_Nullable TGAutoDownloadNetworkNameForKind(TDNetworkTypeKind kind);
NSString *_Nullable TGAutoDownloadNetworkName(TDNetworkType *_Nullable type);
TDNetworkType *_Nullable TGAutoDownloadNetworkType(TDNetworkTypeKind kind);
typedef NS_ENUM(NSInteger, TGAutoDownloadPreset) {
	TGAutoDownloadPresetNone,
	TGAutoDownloadPresetLow,
	TGAutoDownloadPresetMedium,
	TGAutoDownloadPresetHigh,
};

NSString *_Nullable TGAutoDownloadPresetName(TGAutoDownloadPreset preset);
TGAutoDownloadPreset TGAutoDownloadPresetNamed(NSString *_Nullable name);
TDAutoDownloadSettings *_Nullable TGAutoDownloadPresetSettings(TDAutoDownloadSettingsPresets *_Nullable presets,
		TGAutoDownloadPreset preset);
TDError *TGAutoDownloadMissingPresetError(TGAutoDownloadPreset preset);
TDAutoDownloadSettings *_Nullable TGAutoDownloadSettingsFromLegacyMirror(NSDictionary *_Nullable legacy);
TDAutoDownloadSettings *_Nullable TGAutoDownloadSettingsFromStored(NSDictionary *_Nullable stored);
NSDictionary *TGAutoDownloadMirrorAfterLegacyMigration(NSDictionary *_Nullable stored, NSDictionary *legacy);

NS_ASSUME_NONNULL_END
