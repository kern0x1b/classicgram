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

TGTestOutcome TGLoginSessionTestForgotFailureOpensResetOptions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession forgotOutcomeForError:YES], TGLoginForgotOutcomeResetOptions,
			"a Forgot that fails opens the reset options");
	TGTestExpectEqualInteger(&outcome, [TGLoginSession forgotOutcomeForError:NO], TGLoginForgotOutcomeRecovery,
			"a Forgot that succeeds goes to the recovery code step, not the reset options");

	return outcome;
}

TGTestOutcome TGLoginSessionTestDeletionConfirmedOnlyByItsOwnDeleteButton(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGLoginSession deletionConfirmedForAlertTag:93 buttonIndex:1 deleteTag:93 deleteButtonIndex:1],
			"the confirmation's Delete button confirms the deletion");
	TGTestExpectTrue(&outcome, ![TGLoginSession deletionConfirmedForAlertTag:93 buttonIndex:0 deleteTag:93 deleteButtonIndex:1],
			"the confirmation's Cancel button does not confirm the deletion");
	TGTestExpectTrue(&outcome, ![TGLoginSession deletionConfirmedForAlertTag:92 buttonIndex:1 deleteTag:93 deleteButtonIndex:1],
			"another alert's button never confirms the deletion");
	TGTestExpectTrue(&outcome, ![TGLoginSession deletionConfirmedForAlertTag:93 buttonIndex:-1 deleteTag:93 deleteButtonIndex:1],
			"a dismissed confirmation does not confirm the deletion");

	return outcome;
}

TGTestOutcome TGLoginSessionTestFloodWaitShownOnlyWithRetryTime(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGLoginSession errorShowsFloodWaitForRetryAfterSeconds:-1],
			"an error without a retry time shows the generic message");
	TGTestExpectTrue(&outcome, [TGLoginSession errorShowsFloodWaitForRetryAfterSeconds:0],
			"an error with a zero retry time shows the flood wait");
	TGTestExpectTrue(&outcome, [TGLoginSession errorShowsFloodWaitForRetryAfterSeconds:30],
			"an error with a retry time shows the flood wait");

	return outcome;
}

TGTestOutcome TGLoginSessionTestNewPasswordStepsHandOffInOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGLoginSession newPasswordStepAfter:TGLoginStepNewPassword], TGLoginStepNewPasswordConfirm,
			"the new password hands off to its confirmation");
	TGTestExpectEqualInteger(&outcome, [TGLoginSession newPasswordStepAfter:TGLoginStepNewPasswordConfirm], TGLoginStepNewPasswordHint,
			"the confirmation hands off to the hint");
	TGTestExpectEqualInteger(&outcome, [TGLoginSession newPasswordStepAfter:TGLoginStepNewPasswordHint], TGLoginStepNewPasswordHint,
			"the hint is the last of the new-password steps");
	TGTestExpectEqualInteger(&outcome, [TGLoginSession newPasswordStepAfter:TGLoginStepPassword], TGLoginStepPassword,
			"a step outside the new-password steps is its own next step");

	return outcome;
}

TGTestOutcome TGLoginSessionTestConfirmationMustMatchPendingPassword(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGLoginSession confirmationMatches:@"secret" pendingPassword:@"secret"],
			"a matching confirmation is accepted");
	TGTestExpectTrue(&outcome, ![TGLoginSession confirmationMatches:@"secre" pendingPassword:@"secret"],
			"a different confirmation is refused");
	TGTestExpectTrue(&outcome, ![TGLoginSession confirmationMatches:@"" pendingPassword:@""],
			"an empty confirmation never matches an empty password");
	TGTestExpectTrue(&outcome, ![TGLoginSession confirmationMatches:@"secret" pendingPassword:nil],
			"a confirmation with no pending password is refused");

	return outcome;
}

TGTestOutcome TGLoginSessionTestHintMayNotBeThePassword(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGLoginSession hintIsAllowed:@"" forPassword:@"secret"],
			"an empty hint is allowed");
	TGTestExpectTrue(&outcome, [TGLoginSession hintIsAllowed:@"cat" forPassword:@"secret"],
			"a hint that is not the password is allowed");
	TGTestExpectTrue(&outcome, ![TGLoginSession hintIsAllowed:@"secret" forPassword:@"secret"],
			"a hint equal to the password is refused");

	return outcome;
}

TGTestOutcome TGLoginSessionTestNewPasswordNeedsCodeAndPassword(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGLoginSession canFinishNewPasswordWithRecoveryCode:@"123456" password:@"secret"],
			"a new password can be sent with the recovery code");
	TGTestExpectTrue(&outcome, ![TGLoginSession canFinishNewPasswordWithRecoveryCode:nil password:@"secret"],
			"a new password is not sent without the recovery code");
	TGTestExpectTrue(&outcome, ![TGLoginSession canFinishNewPasswordWithRecoveryCode:@"123456" password:@""],
			"a new password is not sent without a password");

	return outcome;
}

TGTestOutcome TGLoginSessionTestEmailPatternMeansAccepted(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGLoginSession emailPatternAccepted:@"a***@example.com"],
			"an email with a code pattern is accepted");
	TGTestExpectTrue(&outcome, ![TGLoginSession emailPatternAccepted:@""],
			"an email with no code pattern is not accepted");
	TGTestExpectTrue(&outcome, ![TGLoginSession emailPatternAccepted:nil],
			"an email with no pattern at all is not accepted");

	return outcome;
}

TGTestOutcome TGLoginSessionTestPendingEmailResetCountsDown(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	TGTestExpectTrue(&outcome, [session applyEmailResetState:TGLoginEmailResetStatePending resetIn:30],
			"a pending reset runs a countdown");
	TGTestExpectEqualInteger(&outcome, session.resendSeconds, 30, "a pending reset counts down from its time");
	TGTestExpectTrue(&outcome, !session.suppressResendButton, "a pending reset keeps the resend item");

	TGTestExpectTrue(&outcome, ![session applyEmailResetState:TGLoginEmailResetStatePending resetIn:0],
			"a pending reset with no time left runs no countdown");

	return outcome;
}

TGTestOutcome TGLoginSessionTestAvailableEmailResetEnablesResend(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	session.resendSeconds = 12;
	TGTestExpectTrue(&outcome, ![session applyEmailResetState:TGLoginEmailResetStateAvailable resetIn:0],
			"an available reset runs no countdown");
	TGTestExpectEqualInteger(&outcome, session.resendSeconds, 0, "an available reset clears the countdown");
	TGTestExpectTrue(&outcome, !session.suppressResendButton, "an available reset keeps the resend item");

	return outcome;
}

TGTestOutcome TGLoginSessionTestTermsPopupMessageFollowsItsRules(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGLoginSession termsPopupMessageWhenShown:NO text:@"Terms" minAgeLine:@"Age"] == nil,
			"terms the server does not ask to show raise no alert");
	TGTestExpectTrue(&outcome, [TGLoginSession termsPopupMessageWhenShown:YES text:@"" minAgeLine:nil] == nil,
			"terms with no text and no age line raise no alert");
	TGTestExpectTrue(&outcome, [[TGLoginSession termsPopupMessageWhenShown:YES text:@"Terms" minAgeLine:nil] isEqualToString:@"Terms"],
			"terms text alone is the whole message");
	TGTestExpectTrue(&outcome, [[TGLoginSession termsPopupMessageWhenShown:YES text:@"" minAgeLine:@"Age 13"] isEqualToString:@"Age 13"],
			"an age line alone is the whole message");
	TGTestExpectTrue(&outcome,
			[[TGLoginSession termsPopupMessageWhenShown:YES text:@"Terms" minAgeLine:@"Age 13"] isEqualToString:@"Terms\n\nAge 13"],
			"the age line follows the terms after a blank line");

	return outcome;
}

TGTestOutcome TGLoginSessionTestRegistrationNamesAreTrimmed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [[TGLoginSession trimmedRegistrationName:@"  Anna \n"] isEqualToString:@"Anna"],
			"a typed name loses its surrounding whitespace");
	TGTestExpectTrue(&outcome, [[TGLoginSession trimmedRegistrationName:@"   "] isEqualToString:@""],
			"a name of only whitespace is empty");
	TGTestExpectTrue(&outcome, [[TGLoginSession trimmedRegistrationName:nil] isEqualToString:@""],
			"a missing last name is empty");
	TGTestExpectTrue(&outcome,
			![TGLoginSession hasSubmittableInput:[TGLoginSession trimmedRegistrationName:@"   "]
										 forStep:TGLoginStepRegistration
									  codeIsText:NO
							  expectedCodeLength:TGLoginDefaultCodeLength
									 countryCode:nil],
			"a first name of only whitespace cannot be sent");

	return outcome;
}

TGTestOutcome TGLoginSessionTestUnavailableEmailResetSuppressesResend(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	session.resendSeconds = 12;
	TGTestExpectTrue(&outcome, ![session applyEmailResetState:TGLoginEmailResetStateUnavailable resetIn:0],
			"an unavailable reset runs no countdown");
	TGTestExpectTrue(&outcome, session.suppressResendButton, "an unavailable reset suppresses the resend item");
	TGTestExpectEqualInteger(&outcome, session.resendSeconds, 0, "an unavailable reset clears the countdown");

	return outcome;
}
