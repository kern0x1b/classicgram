#import "tg_call_end_text_tests.h"
#import "../../src/Screens/Calls/TGCallEndText.h"

TGTestOutcome TGCallEndTextTestNoAnswerReasonMapsToLocalizedNoAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonNoAnswer, @"Call Failed");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"No Answer"],
			"the NoAnswer reason must resolve to the localized No Answer status, not be shown raw");

	return outcome;
}

TGTestOutcome TGCallEndTextTestDeclinedReasonMapsToBusy(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonDeclined, @"Call Failed");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Busy"],
			"a declined call must read Busy, the wording the call screen uses for a refused call");

	return outcome;
}

TGTestOutcome TGCallEndTextTestDisconnectedReasonMapsToCallFailed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonDisconnected, @"Call Ended");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Call Failed"],
			"a disconnect must read Call Failed rather than inheriting whichever fallback the caller passed");

	return outcome;
}

TGTestOutcome TGCallEndTextTestCallEndedReasonMapsToCallEnded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonCallEnded, @"Call Failed");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Call Ended"],
			"a normally ended call must read Call Ended, not the failure fallback");

	return outcome;
}

TGTestOutcome TGCallEndTextTestMovedToGroupCallReasonMapsToMovedToGroupCall(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonMovedToGroupCall, @"Call Ended");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Moved to a Group Call"],
			"a call upgraded into a group call must say so instead of reading as an ordinary ended call");

	return outcome;
}

TGTestOutcome TGCallEndTextTestNoneReasonUsesFallback(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGCallEndText(TGCallEndReasonNone, @"Call Failed") isEqualToString:@"Call Failed"],
			"no reason at all must fall back to the caller's status text");

	return outcome;
}

TGTestOutcome TGCallEndTextTestFailedReasonUsesFallbackNotBackendText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonFailed, @"Call Failed");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Call Failed"],
			"a failed call must render as the localized fallback: the backend error text is never stored as a "
			"displayable reason, so it cannot reach the user verbatim");

	return outcome;
}
