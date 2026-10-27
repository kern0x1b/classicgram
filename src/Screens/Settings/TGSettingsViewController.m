#import "TGAccountManager.h"
#import "TGLocalization.h"
#import "TGSettingsViewController.h"
#import "TGSettingsViewControllerInternal.h"
#import "TGStrings.h"
#import "RootViewController.h"

NSString *const TGSettingsPresetDefaultsKey = @"TGAutoDownloadPresetNames";
NSString *const TGSettingsSavedPresetsKey = @"TGAutoDownloadPresetsBeforeSaver";
NSString *const TGSettingsSavedCustomSettingsKey = @"TGAutoDownloadCustomSettingsBeforeSaver";
NSString *const TGSettingsLessCallDataKey = @"TGUseLessDataForCalls";
NSString *const TGSettingsArchiveSuggestionKey = @"TGArchiveSuggestionDismissed";
NSString *TGSettingsReactionSourceKey(void) {
	return [TGAccountManager defaultsKey:@"TGReactionNotificationSource"];
}
NSString *TGSettingsReactionPreviewKey(void) {
	return [TGAccountManager defaultsKey:@"TGReactionNotificationPreview"];
}
NSString *TGSettingsPollVoteSourceKey(void) {
	return [TGAccountManager defaultsKey:@"TGPollVoteNotificationSource"];
}
NSString *const TGSettingsLastProxyKey = @"TGLastEnabledProxyId";
NSString *const TGSettingsContactRegisteredOption =
	@"disable_contact_registered_notifications";
NSString *const TGSettingsStoriesExceptionsScope = @"stories";
NSString *const TGSettingsWallpaperBlurKey = @"TGWallpaperBlurred";
NSString *const TGSettingsTopChatsOption = @"disable_top_chats";

BOOL TGSettingsTabletLayout(void) {
	return [RootViewController isSplitLayoutActive];
}

BOOL TGSettingsShowInDetailPane(UIViewController *sender,
	UIViewController *target) {
	(void)sender;
	if (!target || !TGSettingsTabletLayout())
		return NO;
	return [RootViewController pushInDetail:target];
}

CGFloat TGSettingsScreenWidth(void) {
	return [UIScreen mainScreen].bounds.size.width;
}
NSString *TGSettingsBytes(long long bytes) {
	if (bytes <= 0)
		return TGStr_FileSize_KB(@"0");
	if (bytes < 1024)
		return TGStr_FileSize_KB(@"1");
	if (bytes < 1024 * 1024)
		return TGStr_FileSize_KB([NSString stringWithFormat:@"%lld", bytes / 1024]);
	if (bytes < 1024LL * 1024LL * 1024LL)
		return TGStr_FileSize_MB([NSString stringWithFormat:@"%.1f", bytes / (1024.0 * 1024.0)]);
	return TGStr_FileSize_GB([NSString stringWithFormat:@"%.2f", bytes / (1024.0 * 1024.0 * 1024.0)]);
}
NSString *TGSettingsDuration(double seconds) {
	long long total = (long long)seconds;
	if (total <= 0)
		return TGStr_Settings_DurationNone();
	if (total < 60)
		return TGStr_GroupInfo_SlowmodeSeconds((long)total);
	if (total < 3600)
		return [NSString stringWithFormat:@"%@ %@",
			TGStr_GroupInfo_SlowmodeMinutes((long)(total / 60)),
			TGStr_GroupInfo_SlowmodeSeconds((long)(total % 60))];
	return [NSString stringWithFormat:@"%@ %@",
		TGStr_GroupInfo_SlowmodeHours((long)(total / 3600)),
		TGStr_GroupInfo_SlowmodeMinutes((long)((total % 3600) / 60))];
}

@implementation TGSettingsViewController

@end
