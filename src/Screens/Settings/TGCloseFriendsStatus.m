#import "TGCloseFriendsStatus.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGCloseFriendsFooterText(BOOL loaded, BOOL failed, NSUInteger chosenCount) {
	if (!loaded)
		return TGStr_Channel_NotificationLoading();
	if (failed)
		return TGStr_CloseFriends_LoadFailedFooter();
	if (!chosenCount)
		return TGStr_CloseFriends_EmptyFooter();
	return TGStr_CloseFriends_Footer();
}
