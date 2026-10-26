#import "TGExceptionsListText.h"
#import "TGListStateText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGExceptionsListText(BOOL loaded, BOOL failed) {
	return TGListStateText(loaded, failed,
		TGStr_Channel_NotificationLoading(),
		TGStr_Notifications_ExceptionsLoadFailed(),
		TGStr_Notifications_ExceptionsNone());
}
