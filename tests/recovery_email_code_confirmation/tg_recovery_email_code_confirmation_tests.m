#import "tg_recovery_email_code_confirmation_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Settings/TGRecoveryEmailCodeConfirmation.h"
#import "TDLib.h"

TGTestOutcome TGRecoveryEmailCodeConfirmationTestNilStateIsNotConfirmed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGRecoveryEmailCodeWasConfirmed(nil),
		"a missing state (the genuine-error case) must never be read as a confirmed code");

	return outcome;
}

TGTestOutcome TGRecoveryEmailCodeConfirmationTestMissingPatternIsConfirmed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPasswordState *state = [[TDPasswordState alloc] initWithJSON:@{@"has_recovery_email_address" : @YES}];
	TGTestExpectTrue(&outcome, TGRecoveryEmailCodeWasConfirmed(state),
		"a state with no recovery_email_address_code_info means TDLib's recovery_email_address_code_info is null, so the code was accepted");

	return outcome;
}

TGTestOutcome TGRecoveryEmailCodeConfirmationTestEmptyPatternIsConfirmed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPasswordState *state = [[TDPasswordState alloc] initWithJSON:@{
		@"recovery_email_address_code_info" : TDFixtureJSON(@"emailAddressAuthenticationCodeInfo", @{ @"email_address_pattern" : @""}),
	}];
	TGTestExpectTrue(&outcome, TGRecoveryEmailCodeWasConfirmed(state),
		"an empty email_address_pattern is the typed reading of a null recovery_email_address_code_info, meaning confirmed");

	return outcome;
}

TGTestOutcome TGRecoveryEmailCodeConfirmationTestNonEmptyPatternIsNotConfirmed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPasswordState *state = [[TDPasswordState alloc] initWithJSON:@{
		@"recovery_email_address_code_info" : TDFixtureJSON(@"emailAddressAuthenticationCodeInfo", @{ @"email_address_pattern" : @"jo***@example.com"}),
	}];
	TGTestExpectTrue(&outcome, !TGRecoveryEmailCodeWasConfirmed(state),
		"a still-populated email_address_pattern means TDLib's PasswordState.recovery_email_address_code_info is still non-null, "
		"which per td_api.tl means the wrong or expired code was silently kept pending by account_confirmPasswordEmail, not accepted");

	return outcome;
}
