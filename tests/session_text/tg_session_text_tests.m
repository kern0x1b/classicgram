#import "tg_session_text_tests.h"
#import "TGSessionText.h"

TGTestOutcome TGSessionTextTestApplicationJoinsNameAndVersion(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGSessionApplicationText(@"Telegram", @"11.0");
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Telegram 11.0"],
		"an application name and version are shown as one line, separated by a space");

	return outcome;
}

TGTestOutcome TGSessionTextTestApplicationWithoutVersionIsNameOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGSessionApplicationText(@"Telegram", @"");
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Telegram"],
		"an application with no version is shown by its name alone, without a trailing space");

	return outcome;
}

TGTestOutcome TGSessionTextTestApplicationWithoutNameIsEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGSessionApplicationText(@"", @"11.0");
	TGTestExpectTrue(&outcome, text.length == 0,
		"a session with no application name has no application line, so the version is not shown alone");

	return outcome;
}

TGTestOutcome TGSessionTextTestPlatformJoinsPlatformAndSystemVersion(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGSessionPlatformText(@"iOS", @"6.1.6");
	TGTestExpectTrue(&outcome, [text isEqualToString:@"iOS 6.1.6"],
		"the platform and its system version are shown as one line");

	return outcome;
}

TGTestOutcome TGSessionTextTestPlatformWithOnePartKeepsThatPart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGSessionPlatformText(@"iOS", @"") isEqualToString:@"iOS"],
		"a platform with no system version is shown without a trailing space");
	TGTestExpectTrue(&outcome, [TGSessionPlatformText(@"", @"6.1.6") isEqualToString:@"6.1.6"],
		"a system version with no platform is shown without a leading space");
	TGTestExpectTrue(&outcome, TGSessionPlatformText(@"", @"").length == 0,
		"a session with neither part has no platform text");

	return outcome;
}
