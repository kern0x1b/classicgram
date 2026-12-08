#import "tg_message_index_tests.h"
#import "../support/tg_flatten_message_fixture.h"
#import "../../src/Screens/Chat/TGMessageIndex.h"

static NSArray<TGMessagePresentation *> *TGMessageIndexTestMessages(void) {
	return @[
		TGFlattenMessageFixturePresentation(@{ @"kind" : @"messageText", @"id" : @101, @"text" : @"first" }),
		TGFlattenMessageFixturePresentation(@{ @"kind" : @"messageText", @"id" : @202, @"text" : @"second" }),
	];
}

TGTestOutcome TGMessageIndexTestExistingIdIsFound(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray<TGMessagePresentation *> *messages = TGMessageIndexTestMessages();

	TGTestExpectTrue(&outcome, messages.count == 2 && messages[0].message && messages[1].message,
			"the fixture builds two presentations, each carrying a typed message");
	TGTestExpectEqualInteger(&outcome, TGIndexOfMessageWithId(messages, 101), 0,
			"an id already in the list is found at its position");
	TGTestExpectEqualInteger(&outcome, TGIndexOfMessageWithId(messages, 202), 1,
			"and the second one is found too, not just the first");

	return outcome;
}

TGTestOutcome TGMessageIndexTestNewIdIsNotFound(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray<TGMessagePresentation *> *messages = TGMessageIndexTestMessages();

	TGTestExpectTrue(&outcome, TGIndexOfMessageWithId(messages, 303) == NSNotFound,
			"an id that is not in the list (a new incoming or sent message) reports NSNotFound "
			"instead of throwing, so the caller appends it");

	return outcome;
}

TGTestOutcome TGMessageIndexTestEmptyArrayIsNotFound(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGIndexOfMessageWithId(@[], 101) == NSNotFound,
			"an empty list reports NSNotFound for any id");

	return outcome;
}
