#import "tg_call_end_text_tests.h"
#import "../../src/Screens/Calls/TGCallEndText.h"

TGTestOutcome TGCallEndTextTestMissedMapsToLocalizedNoAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonMissed, @"Call Failed");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"No Answer"],
			"a missed call must resolve to the localized No Answer status");

	return outcome;
}

TGTestOutcome TGCallEndTextTestDeclinedMapsToBusy(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonDeclined, @"Call Failed");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Busy"],
			"a declined call must read Busy, the wording the call screen uses for a refused call");

	return outcome;
}

TGTestOutcome TGCallEndTextTestDisconnectedMapsToCallFailed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonDisconnected, @"Call Ended");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Call Failed"],
			"a disconnected call must read Call Failed");

	return outcome;
}

TGTestOutcome TGCallEndTextTestHungUpMapsToCallEnded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonHungUp, @"Call Failed");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Call Ended"],
			"a hung-up call must read Call Ended");

	return outcome;
}

TGTestOutcome TGCallEndTextTestMovedToGroupCallMapsToMovedToGroupCall(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *result = TGCallEndText(TGCallEndReasonMovedToGroupCall, @"Call Ended");

	TGTestExpectTrue(&outcome, [result isEqualToString:@"Moved to a Group Call"],
			"a call upgraded to a group call must say so");

	return outcome;
}

TGTestOutcome TGCallEndTextTestNoneAndFailedUseTheCallersText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGCallEndText(TGCallEndReasonNone, @"Call Ended") isEqualToString:@"Call Ended"],
			"a call with no discard reason must show the caller's text for its state");
	TGTestExpectTrue(&outcome, [TGCallEndText(TGCallEndReasonFailed, @"Call Failed") isEqualToString:@"Call Failed"],
			"a failed call, including a TDLib call error, must show the caller's localized text, never the error message");

	return outcome;
}
