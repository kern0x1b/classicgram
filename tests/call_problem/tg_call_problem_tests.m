#import "tg_call_problem_tests.h"
#import "../../src/Utilities/TGCallProblem.h"
#import "TDCallProblem.h"

TGTestOutcome TGCallProblemTestEveryKindMapsToItsTDLibKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindEcho).kind == TDCallProblemKindCallProblemEcho,
			"the echo kind must map to the echo problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindNoise).kind == TDCallProblemKindCallProblemNoise,
			"the noise kind must map to the noise problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindInterruptions).kind == TDCallProblemKindCallProblemInterruptions,
			"the interruptions kind must map to the interruptions problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindDistortedSpeech).kind == TDCallProblemKindCallProblemDistortedSpeech,
			"the distorted speech kind must map to the distorted speech problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindSilentLocal).kind == TDCallProblemKindCallProblemSilentLocal,
			"the silent local kind must map to the silent local problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindSilentRemote).kind == TDCallProblemKindCallProblemSilentRemote,
			"the silent remote kind must map to the silent remote problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindDropped).kind == TDCallProblemKindCallProblemDropped,
			"the dropped kind must map to the dropped problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindDistortedVideo).kind == TDCallProblemKindCallProblemDistortedVideo,
			"the distorted video kind must map to the distorted video problem");
	TGTestExpectTrue(&outcome, TGCallProblemForKind(TGCallProblemKindPixelatedVideo).kind == TDCallProblemKindCallProblemPixelatedVideo,
			"the pixelated video kind must map to the pixelated video problem");

	return outcome;
}

TGTestOutcome TGCallProblemTestEveryKindHasItsWireName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGCallProblemName(TGCallProblemKindEcho) isEqualToString:@"echo"],
			"the echo kind must be written as echo");
	TGTestExpectTrue(&outcome, [TGCallProblemName(TGCallProblemKindDistortedSpeech) isEqualToString:@"distortedSpeech"],
			"the distorted speech kind must be written as distortedSpeech");
	TGTestExpectTrue(&outcome, [TGCallProblemName(TGCallProblemKindSilentRemote) isEqualToString:@"silentRemote"],
			"the silent remote kind must be written as silentRemote");
	TGTestExpectTrue(&outcome, [TGCallProblemName(TGCallProblemKindPixelatedVideo) isEqualToString:@"pixelatedVideo"],
			"the pixelated video kind must be written as pixelatedVideo");

	return outcome;
}

TGTestOutcome TGCallProblemTestWrittenJSONCarriesTheTDLibType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *written = [TGCallProblemForKind(TGCallProblemKindPixelatedVideo) jsonRepresentation];
	TGTestExpectTrue(&outcome, [written[@"@type"] isEqualToString:@"callProblemPixelatedVideo"],
			"a problem must be written with its TDLib type name");

	return outcome;
}
