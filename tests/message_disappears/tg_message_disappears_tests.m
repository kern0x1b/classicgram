#import "tg_message_disappears_tests.h"
#import "TDFixtures.h"

#import "../../src/Wire/Flatten/TGDisappearingMedia.h"
#import "TDMessageContent.h"
#import "TDMessage.h"
#import "../../src/Wire/Message/TGMessageModel.h"

#import <Foundation/Foundation.h>
#import "../../src/Wire/Flatten/TGDisappearingMedia.h"

static BOOL TGDisappearsOf(id raw) {
	return [raw isKindOfClass:NSDictionary.class] && TGMessageDisappearsTyped([TDMessage objectWithJSON:raw]);
}

static NSDictionary *TGTestSelfDestructing(NSString *kind, NSString *caption) {
	return @{
		@"id" : @11,
		@"self_destruct_type" : TDFixtureJSON(@"messageSelfDestructTypeImmediately", @{}),
		@"content" : @{@"@type" : kind,
			@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : caption ?: @""})},
	};
}

TGTestOutcome TGMessageDisappearsTestTheMessageCarriesTheTimer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGDisappearsOf(TGTestSelfDestructing(@"messagePhoto", @"x")),
			"TDLib puts self_destruct_type on the message, not on the content, so asking "
			"the content alone could never see a photo sent to be seen once");
	TGTestExpectTrue(&outcome,
		!TGMediaContentDisappears([TDMessageContent objectWithJSON:TGTestSelfDestructing(@"messagePhoto", @"x")[@"content"]]),
		"and the content on its own says nothing about it");

	return outcome;
}

TGTestOutcome TGMessageDisappearsTestContentStillCounts(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *secret = @{@"id" : @12,
		@"content" : TDFixtureJSON(@"messageVideo", @{ @"is_secret" : @YES})};

	TGTestExpectTrue(&outcome, TGDisappearsOf(secret),
			"the blur-until-tapped flag on the content is still enough on its own");

	return outcome;
}

TGTestOutcome TGMessageDisappearsTestAnOrdinaryMessageStays(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *ordinary = TDFixtureJSON(@"message", @{
		@"id" : @13,
		@"content" : TDFixtureJSON(@"messagePhoto", @{
			@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"the harbour"})})});

	TGTestExpectTrue(&outcome, !TGDisappearsOf(ordinary),
			"an ordinary photo is not disappearing media");
	TGTestExpectTrue(&outcome,
		[TGSavedPreview([TDMessage objectWithJSON:ordinary]) isEqualToString:@"the harbour"],
		"and its caption is still what a preview shows");

	return outcome;
}

TGTestOutcome TGMessageDisappearsTestAVoiceNoteOnATimerIsNamed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *voice = TDFixtureJSON(@"message", @{
		@"id" : @14,
		@"self_destruct_type" : TDFixtureJSON(@"messageSelfDestructTypeTimer", @{
			@"self_destruct_time" : @60}),
		@"content" : TDFixtureJSON(@"messageVoiceNote", @{
			@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"the address is"})}),
	});

	TGTestExpectTrue(&outcome,
		[TGSavedPreview([TDMessage objectWithJSON:voice]) isEqualToString:@"Disappearing Voice Message"],
		"a voice note has no is_secret flag of its own, so only the message-level timer "
		"keeps its caption out of a preview");

	return outcome;
}

TGTestOutcome TGMessageDisappearsTestMissingInputIsHandled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGDisappearsOf(nil), "no message, nothing to hide");
	TGTestExpectTrue(&outcome, !TGDisappearsOf(@{@"id" : @15}),
			"and a message with no content either");
	TGTestExpectTrue(&outcome,
			!TGDisappearsOf(@{@"id" : @16, @"self_destruct_type" : @"immediately"}),
			"a self-destruct type that is not the object TDLib sends is not trusted");

	return outcome;
}
