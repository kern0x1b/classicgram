#import "tg_disappearing_media_tests.h"
#import "../../src/Wire/Flatten/TGDisappearingMedia.h"
#import "TDMessageContent.h"

static TDMessageContent *TGDisappearingTestContent(NSString *type, BOOL isSecret) {
	return [TDMessageContent objectWithJSON:@{@"@type" : type,
		@"is_secret" : @(isSecret)}];
}

TGTestOutcome TGDisappearingMediaTestEveryPreviewAgreesOnWhatBurns(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGMediaContentDisappears(TGDisappearingTestContent(@"messagePhoto", YES)),
		"a secret-chat photo disappears");
	TGTestExpectTrue(&outcome, !TGMediaContentDisappears(TGDisappearingTestContent(@"messagePhoto", NO)),
		"an ordinary message does not");
	TGTestExpectTrue(&outcome, !TGMediaContentDisappears(nil),
			"nor no content at all");

	TGTestExpectTrue(&outcome,
		[TGDisappearingMediaLabel(TGDisappearingTestContent(@"messagePhoto", NO))
			isEqualToString:@"Disappearing Photo"],
		"a photo that burns names itself");
	TGTestExpectTrue(&outcome,
		[TGDisappearingMediaLabel(TGDisappearingTestContent(@"messageVideo", NO))
			isEqualToString:@"Disappearing Video"],
		"so does a video");
	TGTestExpectTrue(&outcome,
		[TGDisappearingMediaLabel(TGDisappearingTestContent(@"messageVoiceNote", NO))
			isEqualToString:@"Disappearing Voice Message"],
		"so does a voice message");
	TGTestExpectTrue(&outcome,
		[TGDisappearingMediaLabel(TGDisappearingTestContent(@"messageVideoNote", NO))
			isEqualToString:@"Disappearing Video Message"],
		"so does a round note");
	TGTestExpectTrue(&outcome, TGDisappearingMediaLabel(TGDisappearingTestContent(@"messageText", NO)) == nil,
		"text has no disappearing form, so the caller falls through to its own wording");
	TGTestExpectTrue(&outcome, TGDisappearingMediaLabel(nil) == nil,
			"and neither does a message with no kind");

	return outcome;
}
