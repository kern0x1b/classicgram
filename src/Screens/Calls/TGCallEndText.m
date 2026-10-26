#import "TGCallEndText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGCallEndText(NSString *reason, NSString *fallback) {
	if (![reason isKindOfClass:[NSString class]] || reason.length == 0)
		return fallback;
	if ([reason isEqualToString:@"No answer"])
		return TGStr_Call_StatusNoAnswer();
	if ([reason isEqualToString:@"Declined"])
		return TGStr_Call_StatusBusy();
	if ([reason isEqualToString:@"Disconnected"])
		return TGStr_Call_StatusFailed();
	if ([reason isEqualToString:@"Call ended"])
		return TGStr_Call_StatusEnded();
	if ([reason isEqualToString:@"Moved to a group call"])
		return TGStr_Call_StatusMovedToGroupCall();
	return fallback;
}
