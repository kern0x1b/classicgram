#import "tg_flatten_translation_tests.h"
#import "../../src/Wire/Flatten/TGFlattenTranslation.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenTranslationTestTranscriptFlattensTextResult(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGTrTranscript(@{
		@"@type" : @"speechRecognitionResultText",
		@"text" : @"hello there",
	});

	TGTestExpectTrue(&outcome, [flat[@"state"] isEqualToString:@"text"],
			"a speechRecognitionResultText must flatten with state \"text\"");
	TGTestExpectTrue(&outcome, [flat[@"text"] isEqualToString:@"hello there"],
			"a speechRecognitionResultText must carry its recognized text");
	TGTestExpectTrue(&outcome, [flat[@"error"] isEqualToString:@""],
			"a successful transcript must carry an empty error");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptFlattensPendingResult(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGTrTranscript(@{
		@"@type" : @"speechRecognitionResultPending",
		@"partial_text" : @"hello th",
	});

	TGTestExpectTrue(&outcome, [flat[@"state"] isEqualToString:@"pending"],
			"a speechRecognitionResultPending must flatten with state \"pending\"");
	TGTestExpectTrue(&outcome, [flat[@"text"] isEqualToString:@"hello th"],
			"a pending transcript must carry its partial_text as text");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptFlattensErrorResultWithMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGTrTranscript(@{
		@"@type" : @"speechRecognitionResultError",
		@"error" : @{@"@type" : @"error", @"code" : @400, @"message" : @"Audio too short"},
	});

	TGTestExpectTrue(&outcome, [flat[@"state"] isEqualToString:@"error"],
			"a speechRecognitionResultError must flatten with state \"error\"");
	TGTestExpectTrue(&outcome, [flat[@"text"] isEqualToString:@""],
			"an error transcript must carry an empty text");
	TGTestExpectTrue(&outcome, [flat[@"error"] isEqualToString:@"Audio too short"],
			"an error transcript with a message must carry that message verbatim");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptFallsBackWhenErrorHasNoMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGTrTranscript(@{
		@"@type" : @"speechRecognitionResultError",
		@"error" : @{@"@type" : @"error", @"code" : @400},
	});

	TGTestExpectTrue(&outcome, [flat[@"error"] length] > 0,
			"an error transcript with no message must still carry a non-empty fallback error string");

	return outcome;
}

TGTestOutcome TGFlattenTranslationTestTranscriptReturnsNilForUnknownType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTrTranscript(@{@"@type" : @"somethingElse"}) == nil,
			"an unrecognized transcript type must flatten to nil");
	TGTestExpectTrue(&outcome, TGTrTranscript(nil) == nil,
			"a nil transcript payload must flatten to nil, not crash");

	return outcome;
}
