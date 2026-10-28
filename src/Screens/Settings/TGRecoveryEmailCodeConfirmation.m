#import "TGRecoveryEmailCodeConfirmation.h"
#import "TDLib.h"

BOOL TGRecoveryEmailCodeWasConfirmed(TDPasswordState *state) {
	if (!state)
		return NO;
	return !state.recoveryEmailAddressCodeInfo.emailAddressPattern.length;
}
