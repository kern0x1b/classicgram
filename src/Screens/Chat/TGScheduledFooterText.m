#import "TGScheduledFooterText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGScheduledFooterText(BOOL loaded, BOOL failed, NSUInteger count, BOOL remindersStyle) {
	if (!loaded)
		return TGStr_Channel_NotificationLoading();
	if (failed)
		return TGStr_ScheduledMessages_LoadFailedFooter();
	if (!count)
		return remindersStyle
			? TGStr_ScheduledMessages_NothingToRemindFooter()
			: TGStr_ScheduledMessages_NothingToSendFooter();
	return remindersStyle
		? TGStr_ScheduledMessages_TapReminderFooter()
		: TGStr_ScheduledMessages_TapMessageFooter();
}
