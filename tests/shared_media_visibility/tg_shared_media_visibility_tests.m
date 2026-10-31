#import "tg_shared_media_visibility_tests.h"
#import "TDFixtures.h"

#import "../../src/Screens/Media/TGSharedMediaVisibility.h"
#import "TDLib.h"

#import <Foundation/Foundation.h>

static TDMessage *TGSharedMediaVisibilityMessage(NSDictionary *content, NSDictionary *selfDestructType) {
	NSMutableDictionary *json = [TDFixtureJSON(@"message", @{}) mutableCopy];
	if (content)
		json[@"content"] = content;
	if (selfDestructType)
		json[@"self_destruct_type"] = selfDestructType;
	return (TDMessage *)[TDObject objectWithJSON:json];
}

TGTestOutcome TGSharedMediaVisibilityTestOrdinaryMediaIsListed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGSharedMediaShowsMessage(TGSharedMediaVisibilityMessage(TDFixtureJSON(@"messagePhoto", @{
		@"photo" : @{@"sizes" : @[]},
	}),
								   nil)),
		"an ordinary photo belongs in Shared Media");
	TGTestExpectTrue(&outcome, TGSharedMediaShowsMessage(TGSharedMediaVisibilityMessage(TDFixtureJSON(@"messageDocument", @{}), nil)),
		"and so does a file");

	return outcome;
}

TGTestOutcome TGSharedMediaVisibilityTestViewOnceMediaIsNot(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGSharedMediaShowsMessage(TGSharedMediaVisibilityMessage(TDFixtureJSON(@"messagePhoto", @{}), TDFixtureJSON(@"messageSelfDestructTypeImmediately", @{}))),
		"a photo meant to be seen once must not sit in Shared Media afterwards, "
		"where its thumbnail can be opened again");
	TGTestExpectTrue(&outcome, !TGSharedMediaShowsMessage(TGSharedMediaVisibilityMessage(TDFixtureJSON(@"messageVideo", @{}), TDFixtureJSON(@"messageSelfDestructTypeTimer", @{
		@"self_destruct_time" : @30}))),
		"and neither does a video on a timer");

	return outcome;
}

TGTestOutcome TGSharedMediaVisibilityTestSecretMediaIsNot(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGSharedMediaShowsMessage(TGSharedMediaVisibilityMessage(TDFixtureJSON(@"messagePhoto", @{
		@"is_secret" : @YES,
	}),
								   nil)),
		"secret-chat media is not shared media either");

	return outcome;
}

TGTestOutcome TGSharedMediaVisibilityTestMissingContentIsNotListed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGSharedMediaShowsMessage(TGSharedMediaVisibilityMessage(nil, nil)),
		"a message with no content at all has nothing to list");
	TGTestExpectTrue(&outcome, !TGSharedMediaShowsMessage(nil),
		"and neither has no message at all");

	return outcome;
}
