#import "tg_link_preview_fetch_decision_tests.h"
#import "../../src/Screens/Chat/TGLinkPreviewFetchDecision.h"
#import "TDLib.h"

TGTestOutcome TGLinkPreviewFetchDecisionTestEmptyTextIsNotCandidate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGLinkPreviewFetchCandidateText(@""),
			"empty text must never trigger a link preview fetch");

	return outcome;
}

TGTestOutcome TGLinkPreviewFetchDecisionTestNilTextIsNotCandidate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGLinkPreviewFetchCandidateText(nil),
			"nil text must never trigger a link preview fetch");

	return outcome;
}

TGTestOutcome TGLinkPreviewFetchDecisionTestPlainTextIsCandidate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGLinkPreviewFetchCandidateText(@"hello there"),
			"ordinary text with no obvious scheme must still be attempted, since TDLib decides");

	return outcome;
}

TGTestOutcome TGLinkPreviewFetchDecisionTestBareDomainTextIsCandidate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGLinkPreviewFetchCandidateText(@"example.com/path"),
			"a bare domain with no http prefix must be attempted, since TDLib can still find it");

	return outcome;
}

TGTestOutcome TGLinkPreviewFetchDecisionTestNilOptionsAreNotDisabled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDLinkPreviewOptions *options = nil;
	TGTestExpectTrue(&outcome, !options.isDisabled,
			"a message with no stored options must not be treated as disabled");

	return outcome;
}

TGTestOutcome TGLinkPreviewFetchDecisionTestExplicitIsDisabledTrueIsDisabled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDLinkPreviewOptions *options = [TDLinkPreviewOptions objectWithJSON:@{@"is_disabled" : @YES}];
	TGTestExpectTrue(&outcome, options.isDisabled,
			"a sender's explicit is_disabled must be honored on redisplay");

	return outcome;
}

TGTestOutcome TGLinkPreviewFetchDecisionTestExplicitIsDisabledFalseIsNotDisabled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDLinkPreviewOptions *options = [TDLinkPreviewOptions objectWithJSON:@{@"is_disabled" : @NO}];
	TGTestExpectTrue(&outcome, !options.isDisabled,
			"an explicit is_disabled of false must not suppress the preview");

	return outcome;
}

TGTestOutcome TGLinkPreviewFetchDecisionTestMissingIsDisabledKeyIsNotDisabled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDLinkPreviewOptions *options = [TDLinkPreviewOptions objectWithJSON:@{@"url" : @"https://example.com"}];
	TGTestExpectTrue(&outcome, !options.isDisabled,
			"a missing is_disabled key must default to not disabled");

	return outcome;
}
