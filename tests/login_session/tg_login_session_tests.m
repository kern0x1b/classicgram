#import "tg_login_session_tests.h"
#import "../../src/Screens/Login/TGLoginSession.h"

TGTestOutcome TGLoginSessionTestNewSessionStartsAtPhoneWithNothingSaved(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	TGTestExpectEqualInteger(&outcome, session.currentStep, TGLoginStepPhone,
			"a new login starts at the phone step");
	TGTestExpectTrue(&outcome, session.savedPhoneNumber == nil,
			"a new login has no saved phone number");
	TGTestExpectEqualInteger(&outcome, session.resendSeconds, 0,
			"a new login has no resend countdown");
	TGTestExpectTrue(&outcome, !session.codeIsText && !session.codeIsPhrase,
			"a new login expects digits, not text");

	return outcome;
}

TGTestOutcome TGLoginSessionTestNeitherWordNorPhraseIsNumericCode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession codeKindForWord:NO phrase:NO], TGLoginCodeKindNumeric,
			"a code that is neither a word nor a phrase is digits");

	return outcome;
}

TGTestOutcome TGLoginSessionTestWordOnlyIsWordCode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession codeKindForWord:YES phrase:NO], TGLoginCodeKindWord,
			"a word code without a phrase flag is a word");

	return outcome;
}

TGTestOutcome TGLoginSessionTestPhraseWinsOverWord(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession codeKindForWord:YES phrase:YES], TGLoginCodeKindPhrase,
			"when both flags are set the code is a phrase, as the server's phrase kind wins");

	return outcome;
}

TGTestOutcome TGLoginSessionTestPhraseIsPhraseCode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession codeKindForWord:NO phrase:YES], TGLoginCodeKindPhrase,
			"a phrase code without a word flag is a phrase");

	return outcome;
}

TGTestOutcome TGLoginSessionTestReportedCodeLengthIsUsed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession codeLengthForReportedLength:6], 6,
			"a reported code length of six is used as it is");

	return outcome;
}

TGTestOutcome TGLoginSessionTestZeroCodeLengthFallsBackToFive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession codeLengthForReportedLength:0], 5,
			"a server that reports no length gets the five-digit default");

	return outcome;
}

TGTestOutcome TGLoginSessionTestNegativeCodeLengthFallsBackToFive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession codeLengthForReportedLength:-1], 5,
			"a negative length is not a length, so the default applies");

	return outcome;
}

TGTestOutcome TGLoginSessionTestWordKindIsTextNotPhrase(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	[session applyCodeKind:TGLoginCodeKindWord];
	TGTestExpectTrue(&outcome, session.codeIsText, "a word code is typed as text");
	TGTestExpectTrue(&outcome, !session.codeIsPhrase, "a word code is not a phrase");

	return outcome;
}

TGTestOutcome TGLoginSessionTestPhraseKindIsTextAndPhrase(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	[session applyCodeKind:TGLoginCodeKindPhrase];
	TGTestExpectTrue(&outcome, session.codeIsText, "a phrase code is typed as text");
	TGTestExpectTrue(&outcome, session.codeIsPhrase, "a phrase code is a phrase");

	return outcome;
}

TGTestOutcome TGLoginSessionTestNumericKindClearsBothTextFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	[session applyCodeKind:TGLoginCodeKindPhrase];
	[session applyCodeKind:TGLoginCodeKindNumeric];
	TGTestExpectTrue(&outcome, !session.codeIsText, "digits clear the text flag");
	TGTestExpectTrue(&outcome, !session.codeIsPhrase, "digits clear the phrase flag");

	return outcome;
}

TGTestOutcome TGLoginSessionTestCountdownSetsSecondsAndClearsCallState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	session.callRequestState = 2;
	[session beginCountdownForTimeout:60];
	TGTestExpectEqualInteger(&outcome, session.resendSeconds, 60,
			"a countdown of sixty seconds is stored as sixty seconds");
	TGTestExpectEqualInteger(&outcome, session.callRequestState, 0,
			"starting a countdown clears the call request state");

	return outcome;
}

TGTestOutcome TGLoginSessionTestCountingDownOnlyWhileSecondsArePositive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	TGTestExpectTrue(&outcome, ![session isCountingDown], "no countdown at the start");
	[session beginCountdownForTimeout:1];
	TGTestExpectTrue(&outcome, [session isCountingDown], "one second left is still counting down");
	session.resendSeconds = 0;
	TGTestExpectTrue(&outcome, ![session isCountingDown], "zero seconds left is not counting down");

	return outcome;
}

TGTestOutcome TGLoginSessionTestSessionsDoNotShareState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *first = [[TGLoginSession alloc] init];
	TGLoginSession *second = [[TGLoginSession alloc] init];
	first.savedPhoneNumber = @"+100000000";
	first.currentStep = TGLoginStepCode;
	[first beginCountdownForTimeout:30];
	TGTestExpectTrue(&outcome, second.savedPhoneNumber == nil, "a second login does not see the first phone number");
	TGTestExpectEqualInteger(&outcome, second.currentStep, TGLoginStepPhone, "a second login is still at the phone step");
	TGTestExpectEqualInteger(&outcome, second.resendSeconds, 0, "a second login has no countdown");

	return outcome;
}
