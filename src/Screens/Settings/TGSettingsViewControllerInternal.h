#import <UIKit/UIKit.h>
#import "TGSettingsViewController.h"
#import "TGInAppNotificationPreferences.h"

extern NSString *const TGSettingsPresetDefaultsKey;
extern NSString *const TGSettingsSavedPresetsKey;
extern NSString *const TGSettingsSavedCustomSettingsKey;
extern NSString *const TGSettingsLessCallDataKey;
extern NSString *const TGSettingsArchiveSuggestionKey;
extern NSString *TGSettingsReactionSourceKey(void);
extern NSString *TGSettingsReactionPreviewKey(void);
extern NSString *TGSettingsPollVoteSourceKey(void);
extern NSString *const TGSettingsLastProxyKey;
extern NSString *const TGSettingsContactRegisteredOption;
extern NSString *const TGSettingsStoriesExceptionsScope;
extern NSString *const TGSettingsWallpaperBlurKey;
extern NSString *const TGSettingsTopChatsOption;

BOOL TGSettingsTabletLayout(void);

BOOL TGSettingsShowInDetailPane(UIViewController *sender,
	UIViewController *target);

CGFloat TGSettingsScreenWidth(void);

NSString *TGSettingsBytes(long long bytes);

NSString *TGSettingsDuration(double seconds);

@interface TGSettingsViewController (Shape)

+ (NSArray *)networkKinds;
+ (NSArray *)networkTitles;
+ (NSArray *)presetNames;

@end
