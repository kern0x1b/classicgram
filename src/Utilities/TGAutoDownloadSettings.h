#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

#import "TDNetworkType.h"

@class TDAutoDownloadSettings;
@class TDAutoDownloadSettingsPresets;
@class TDError;

NSString *_Nullable TGAutoDownloadNetworkNameForKind(TDNetworkTypeKind kind);
NSString *_Nullable TGAutoDownloadNetworkName(TDNetworkType *_Nullable type);
TDNetworkType *_Nullable TGAutoDownloadNetworkType(TDNetworkTypeKind kind);
TDNetworkTypeKind TGAutoDownloadNetworkKindNamed(NSString *_Nullable name);
TDNetworkType *_Nullable TGAutoDownloadNetworkTypeNamed(NSString *_Nullable name);
TDAutoDownloadSettings *_Nullable TGAutoDownloadPresetNamed(TDAutoDownloadSettingsPresets *_Nullable presets,
		NSString *_Nullable name);
TDError *TGAutoDownloadMissingPresetError(NSString *name);
TDAutoDownloadSettings *_Nullable TGAutoDownloadSettingsFromLegacyMirror(NSDictionary *_Nullable legacy);
TDAutoDownloadSettings *_Nullable TGAutoDownloadSettingsFromStored(NSDictionary *_Nullable stored);
NSDictionary *TGAutoDownloadMirrorAfterLegacyMigration(NSDictionary *_Nullable stored, NSDictionary *legacy);

NS_ASSUME_NONNULL_END
