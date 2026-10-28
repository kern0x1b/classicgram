#import "tg_messages_derivation_tests.h"
#import <Foundation/Foundation.h>
#import "TGMessagesDerivation.h"
#import "TDOk.h"

TGTestOutcome TGMessagesDerivationTestPinnedListFindsItsMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *pinned = @[
		@{@"id" : @(1001), @"text" : @"first"},
		@{@"id" : @(2002), @"text" : @"second"},
	];
	TGTestExpectTrue(&outcome, TGMessagesContainsMessageId(pinned, 2002),
			"a message in the pinned list must be reported as pinned");
	TGTestExpectTrue(&outcome, !TGMessagesContainsMessageId(pinned, 3003),
			"a message missing from the pinned list must not be reported as pinned");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestPinnedListIgnoresMalformedEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *pinned = @[
		@"not a message",
		@{@"text" : @"no identifier"},
		@{@"id" : @"4004"},
	];
	TGTestExpectTrue(&outcome, !TGMessagesContainsMessageId(pinned, 4004),
			"an identifier that is not a number must not match a message");
	TGTestExpectTrue(&outcome, !TGMessagesContainsMessageId(pinned, 0),
			"an entry without an identifier must not match the zero identifier");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestEmptyPinnedListContainsNothing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGMessagesContainsMessageId(@[], 1),
			"an empty pinned list must not report any message as pinned");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestPinOkDecodesFromWire(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDOk *ok = [TDOk objectWithJSON:@{@"@type" : @"ok"}];
	TGTestExpectTrue(&outcome, ok != nil, "the ok result of a pin or delete must decode as a typed object");

	return outcome;
}
