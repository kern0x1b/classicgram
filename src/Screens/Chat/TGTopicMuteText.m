#import "TGTopicMuteText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGTopicMuteText(NSInteger seconds) {
	if (seconds <= 0)
		return TGStr_UserInfo_NotificationsEnabled();
	if (seconds >= 366 * 24 * 3600)
		return TGStr_Notifications_ExceptionsMuted();
	if (seconds >= 24 * 3600)
		return TGStr_MutedForTime_Prefix(TGStr_MutedForTime_Days((long)(seconds / (24 * 3600))));
	if (seconds >= 3600)
		return TGStr_MutedForTime_Prefix(TGStr_MutedForTime_Hours((long)(seconds / 3600)));
	return TGStr_MutedForTime_Prefix(TGStr_MutedForTime_Minutes((long)MAX((NSInteger)1, seconds / 60)));
}
