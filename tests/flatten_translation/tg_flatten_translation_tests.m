#import "tg_flatten_translation_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGFlattenTranslationAnswer.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenTranslationTestTranscriptTextResultReadsItsText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSpeechRecognitionResult *result = [TDSpeechRecognitionResult objectWithJSON:TDFixtureJSON(@"speechRecognitionResultText", @{
		@"text" : @"hello there",
	})];

	TGTestExpectTrue(&outcome, result.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultText,
		"a speechRecognitionResultText must be read as a text transcript");
	TGTestExpectTrue(&outcome, [TGTranscriptText(result) isEqualToString:@"hello there"],
		"a speechRecognitionResultText must carry its recognized text");
	TGTestExpectTrue(&outcome, [TGTranscriptErrorText(result) isEqualToString:@""],
		"a successful transcript must carry an empty error");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptPendingResultReadsPartialText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSpeechRecognitionResult *result = [TDSpeechRecognitionResult objectWithJSON:TDFixtureJSON(@"speechRecognitionResultPending", @{
		@"partial_text" : @"hello th",
	})];

	TGTestExpectTrue(&outcome, result.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultPending,
		"a speechRecognitionResultPending must be read as a pending transcript");
	TGTestExpectTrue(&outcome, [TGTranscriptText(result) isEqualToString:@"hello th"],
		"a pending transcript must carry its partial_text as text");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptErrorResultCarriesItsMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSpeechRecognitionResult *result = [TDSpeechRecognitionResult objectWithJSON:TDFixtureJSON(@"speechRecognitionResultError", @{
		@"error" : TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"Audio too short"}),
	})];

	TGTestExpectTrue(&outcome, result.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultError,
		"a speechRecognitionResultError must be read as an error transcript");
	TGTestExpectTrue(&outcome, [TGTranscriptText(result) isEqualToString:@""],
		"an error transcript must carry an empty text");
	TGTestExpectTrue(&outcome, [TGTranscriptErrorText(result) isEqualToString:@"Audio too short"],
		"an error transcript with a message must carry that message verbatim");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptErrorResultFallsBackWhenItHasNoMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSpeechRecognitionResult *result = [TDSpeechRecognitionResult objectWithJSON:TDFixtureJSON(@"speechRecognitionResultError", @{
		@"error" : TDFixtureJSON(@"error", @{ @"code" : @400}),
	})];

	TGTestExpectTrue(&outcome, [TGTranscriptErrorText(result) length] > 0,
		"an error transcript with no message must still carry a non-empty fallback error string");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptNilMessageHasNoTranscript(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTranscriptOfMessage(nil) == nil,
		"a message without a transcript must read as nil, not crash");
	TGTestExpectTrue(&outcome, [TGTranscriptText(nil) isEqualToString:@""],
		"a missing transcript must read as empty text");
	TGTestExpectTrue(&outcome, [TGTranscriptErrorText(nil) isEqualToString:@""],
		"a missing transcript must read as an empty error");

	return outcome;
}
