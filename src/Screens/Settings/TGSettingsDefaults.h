#import <Foundation/Foundation.h>

extern NSString *const TGSettingsPresetDefaultsKey;
extern NSString *const TGSettingsSavedPresetsKey;
extern NSString *const TGSettingsSavedCustomSettingsKey;

void TGSettingsResetAutoDownloadPresetCacheForAccountSwitch(void);
void TGSettingsResetDataSaverCacheForAccountSwitch(void);
