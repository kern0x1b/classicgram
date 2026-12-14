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

TGTestOutcome TGLoginSessionTestDigitsOnlyKeepsDigitsInOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [[TGLoginSession digitsOnly:@"+1 (555) 01-2"] isEqualToString:@"1555012"],
			"digits only keeps the digits, in order, and drops every other character");
	TGTestExpectTrue(&outcome, [[TGLoginSession digitsOnly:@""] isEqualToString:@""],
			"an empty string has no digits");

	return outcome;
}

TGTestOutcome TGLoginSessionTestPhoneNeedsFourDigitsAndACountryCode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"1234" forStep:TGLoginStepPhone codeIsText:NO expectedCodeLength:0 countryCode:@"1"],
			"four digits and a country code can be submitted");
	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"123" forStep:TGLoginStepPhone codeIsText:NO expectedCodeLength:0 countryCode:@"1"],
			"three digits are too few");
	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"1234" forStep:TGLoginStepPhone codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"a phone without a country code cannot be submitted");
	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"1234" forStep:TGLoginStepPhone codeIsText:NO expectedCodeLength:0 countryCode:@"+"],
			"a country field with no digits does not count as a country code");

	return outcome;
}

TGTestOutcome TGLoginSessionTestNumericCodeNeedsTheExpectedLength(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"1234" forStep:TGLoginStepCode codeIsText:NO expectedCodeLength:5 countryCode:@""],
			"four digits are short of a five-digit code");
	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"12345" forStep:TGLoginStepCode codeIsText:NO expectedCodeLength:5 countryCode:@""],
			"five digits complete a five-digit code");

	return outcome;
}

TGTestOutcome TGLoginSessionTestTextCodeNeedsTwoCharacters(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"a" forStep:TGLoginStepCode codeIsText:YES expectedCodeLength:5 countryCode:@""],
			"one character is short of a text code");
	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"ab" forStep:TGLoginStepCode codeIsText:YES expectedCodeLength:5 countryCode:@""],
			"two characters complete a text code, whatever the expected digit count");

	return outcome;
}

TGTestOutcome TGLoginSessionTestRegistrationNeedsSomeText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"" forStep:TGLoginStepRegistration codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"an empty name cannot be submitted");
	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"A" forStep:TGLoginStepRegistration codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"a single character name can be submitted");

	return outcome;
}

TGTestOutcome TGLoginSessionTestEmailNeedsAtAndFiveCharacters(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"a@b" forStep:TGLoginStepEmail codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"an address of three characters is too short even with an @");
	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"a@bcd" forStep:TGLoginStepEmail codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"an address with an @ and five characters can be submitted");
	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"abcde" forStep:TGLoginStepEmail codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"an address without an @ cannot be submitted");

	return outcome;
}

TGTestOutcome TGLoginSessionTestEmailAndRecoveryCodesNeedFourCharacters(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"123" forStep:TGLoginStepEmailCode codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"three characters are short of an email code");
	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"1234" forStep:TGLoginStepEmailCode codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"four characters complete an email code");
	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"123" forStep:TGLoginStepRecoveryCode codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"three characters are short of a recovery code");
	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"1234" forStep:TGLoginStepRecoveryCode codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"four characters complete a recovery code");

	return outcome;
}

TGTestOutcome TGLoginSessionTestOtherStepsNeedSomeText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGLoginSession hasSubmittableInput:@"" forStep:TGLoginStepNewPassword codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"an empty new password cannot be submitted");
	TGTestExpectTrue(&outcome, [TGLoginSession hasSubmittableInput:@"x" forStep:TGLoginStepNewPassword codeIsText:NO expectedCodeLength:0 countryCode:@""],
			"any text submits a step with no rule of its own");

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
