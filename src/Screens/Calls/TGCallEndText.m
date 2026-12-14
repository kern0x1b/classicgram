#import "TGCallEndText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGCallEndText(TGCallEndReason reason, NSString *fallback) {
	switch (reason) {
		case TGCallEndReasonNone:
		case TGCallEndReasonFailed:
			return fallback;
		case TGCallEndReasonNoAnswer:
			return TGStr_Call_StatusNoAnswer();
		case TGCallEndReasonDeclined:
			return TGStr_Call_StatusBusy();
		case TGCallEndReasonDisconnected:
			return TGStr_Call_StatusFailed();
		case TGCallEndReasonCallEnded:
			return TGStr_Call_StatusEnded();
		case TGCallEndReasonMovedToGroupCall:
			return TGStr_Call_StatusMovedToGroupCall();
	}
	return fallback;
}
