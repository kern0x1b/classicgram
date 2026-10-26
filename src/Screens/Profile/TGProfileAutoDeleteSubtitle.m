#import "TGProfileAutoDeleteSubtitle.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGProfileAutoDeleteSubtitleForSeconds(NSInteger seconds) {
	if (seconds <= 0)
		return TGStr_PrivacySettings_PasscodeOff();
	if (seconds == 86400)
		return TGStr_Notification_MessageLifetime1d();
	if (seconds == 604800)
		return TGStr_Notification_MessageLifetime1w();
	if (seconds == 2592000)
		return TGStr_MessageTimer_Months(1);
	if (seconds < 60)
		return TGStr_MessageTimer_Seconds(seconds);
	if (seconds < 3600)
		return TGStr_MessageTimer_Minutes(seconds / 60);
	if (seconds < 86400)
		return TGStr_MessageTimer_Hours(seconds / 3600);
	if (seconds < 604800)
		return TGStr_MessageTimer_Days(seconds / 86400);
	return TGStr_MessageTimer_Weeks(seconds / 604800);
}
