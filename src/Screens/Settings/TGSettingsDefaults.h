#import <Foundation/Foundation.h>

extern NSString *const TGSettingsPresetDefaultsKey;
extern NSString *const TGSettingsSavedPresetsKey;
extern NSString *const TGSettingsSavedCustomSettingsKey;
extern NSString *const TGSettingsLessCallDataKey;
extern NSString *const TGSettingsWallpaperBlurKey;

void TGSettingsResetAutoDownloadPresetCacheForAccountSwitch(void);
void TGSettingsResetDataSaverCacheForAccountSwitch(void);
