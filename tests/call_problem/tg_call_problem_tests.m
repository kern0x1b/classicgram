#import "tg_call_problem_tests.h"
#import "../../src/Utilities/TGCallProblem.h"
#import "TDCallProblem.h"

TGTestOutcome TGCallProblemTestEveryNameMapsToItsKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGCallProblemForName(@"echo").kind == TDCallProblemKindCallProblemEcho,
			"the echo key must map to the echo problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"noise").kind == TDCallProblemKindCallProblemNoise,
			"the noise key must map to the noise problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"interruptions").kind == TDCallProblemKindCallProblemInterruptions,
			"the interruptions key must map to the interruptions problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"distortedSpeech").kind == TDCallProblemKindCallProblemDistortedSpeech,
			"the distortedSpeech key must map to the distorted speech problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"silentLocal").kind == TDCallProblemKindCallProblemSilentLocal,
			"the silentLocal key must map to the silent local problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"silentRemote").kind == TDCallProblemKindCallProblemSilentRemote,
			"the silentRemote key must map to the silent remote problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"dropped").kind == TDCallProblemKindCallProblemDropped,
			"the dropped key must map to the dropped problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"distortedVideo").kind == TDCallProblemKindCallProblemDistortedVideo,
			"the distortedVideo key must map to the distorted video problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(@"pixelatedVideo").kind == TDCallProblemKindCallProblemPixelatedVideo,
			"the pixelatedVideo key must map to the pixelated video problem");

	return outcome;
}

TGTestOutcome TGCallProblemTestUnknownAndNilNamesGiveNoProblem(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGCallProblemForName(@"somethingMadeUp") == nil,
			"a name no problem uses must give no problem");
	TGTestExpectTrue(&outcome, TGCallProblemForName(nil) == nil,
			"a nil name must give no problem");

	return outcome;
}

TGTestOutcome TGCallProblemTestWrittenJSONCarriesTheTDLibType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *written = [TGCallProblemForName(@"pixelatedVideo") jsonRepresentation];
	TGTestExpectTrue(&outcome, [written[@"@type"] isEqualToString:@"callProblemPixelatedVideo"],
			"a problem must be written with its TDLib type name");

	return outcome;
}
