#import "tg_messages_derivation_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGMessagesDerivation.h"
#import "TDFormattedText.h"
#import "TDInputChecklistTask.h"
#import "TDMessageSchedulingStateSendAtDate.h"
#import "TDMessageSchedulingStateSendWhenOnline.h"
#import "TDOk.h"
#import "TDLib.h"
#import "../../src/Wire/Message/TGMessageModel.h"

static NSDictionary *TGMessagesDerivationTestEntry(int64_t identifier) {
	return @{TGMessageModelKey : [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{ @"id" : @(identifier)})]};
}

TGTestOutcome TGMessagesDerivationTestPinnedListFindsItsMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *pinned = @[
		TGMessagesDerivationTestEntry(1001),
		TGMessagesDerivationTestEntry(2002),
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

	TDOk *ok = [TDOk objectWithJSON:TDFixtureJSON(@"ok", @{})];
	TGTestExpectTrue(&outcome, ok != nil, "the ok result of a pin or delete must decode as a typed object");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestChecklistTasksMapToInputTasks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TDInputChecklistTask *> *inputTasks = TGMessagesInputChecklistTasks(@[
		@{@"id" : @1, @"text" : @"milk"},
		@{@"id" : @2, @"text" : @""},
	]);
	TGTestExpectEqualInteger(&outcome, inputTasks.count, 2,
			"every well-formed checklist task must be converted");
	TGTestExpectEqualInteger(&outcome, inputTasks.firstObject.identifier, 1,
			"a checklist task must keep its identifier");
	TGTestExpectTrue(&outcome, [inputTasks.firstObject.text.text isEqualToString:@"milk"],
			"a checklist task must keep its text");
	TGTestExpectTrue(&outcome, [inputTasks.lastObject.text.text isEqualToString:@""],
			"an empty checklist task text must be kept as empty, not dropped");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestChecklistTasksRejectMalformedEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGMessagesInputChecklistTasks(@[ @"not a task" ]) == nil,
			"a checklist entry that is not a dictionary must reject the whole list");
	TGTestExpectTrue(&outcome, TGMessagesInputChecklistTasks(@[ @{@"text" : @"no identifier"} ]) == nil,
			"a checklist task without an identifier must reject the whole list");
	TGTestExpectTrue(&outcome, TGMessagesInputChecklistTasks(@[ @{@"id" : @"3", @"text" : @"string id"} ]) == nil,
			"a checklist task whose identifier is not a number must reject the whole list");
	TGTestExpectTrue(&outcome, TGMessagesInputChecklistTasks(@[ @{@"id" : @4, @"text" : @7} ]) == nil,
			"a checklist task whose text is not a string must reject the whole list");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestEmptyChecklistIsValid(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *inputTasks = TGMessagesInputChecklistTasks(@[]);
	TGTestExpectTrue(&outcome, inputTasks != nil && inputTasks.count == 0,
			"an empty checklist must convert to an empty list rather than an error");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestChecklistTaskWireShapeMatchesLegacy(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TDInputChecklistTask *> *inputTasks = TGMessagesInputChecklistTasks(@[ @{@"id" : @4, @"text" : @"Buy eggs"} ]);
	NSDictionary *wire = [inputTasks.firstObject jsonRepresentation];
	NSDictionary *legacy = TDFixtureJSON(@"inputChecklistTask", @{
		@"id" : @4,
		@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Buy eggs", @"entities" : @[]}),
	});
	TGTestExpectTrue(&outcome, [wire isEqualToDictionary:legacy],
			"a checklist task must be sent with the wire shape the legacy dictionary used");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestSchedulingStateWhenOnlineHasNoDate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGMessagesSchedulingState(YES, 0) isKindOfClass:TDMessageSchedulingStateSendWhenOnline.class],
			"send when online without a date must send when online");
	TGTestExpectTrue(&outcome, [TGMessagesSchedulingState(NO, 0) isKindOfClass:TDMessageSchedulingStateSendAtDate.class],
			"a message that is not set to send when online must be scheduled at its date");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestSchedulingStateKeepsTheDate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessageSchedulingStateSendAtDate *atDate = (TDMessageSchedulingStateSendAtDate *)TGMessagesSchedulingState(YES, 1700000000);
	TGTestExpectTrue(&outcome, [atDate isKindOfClass:TDMessageSchedulingStateSendAtDate.class],
			"a scheduled date must win over send when online");
	TGTestExpectEqualInteger(&outcome, atDate.sendDate, 1700000000,
			"the scheduled date must be sent as given");
	TGTestExpectEqualInteger(&outcome, atDate.repeatPeriod, 0,
			"a scheduled message must not repeat");

	return outcome;
}

TGTestOutcome TGMessagesDerivationTestPlainFormattedTextHasNoEntities(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFormattedText *text = TGMessagesPlainFormattedText(@"Shopping");
	TGTestExpectTrue(&outcome, [text.text isEqualToString:@"Shopping"],
			"plain formatted text must carry the given text");
	TGTestExpectEqualInteger(&outcome, text.entities.count, 0,
			"plain formatted text must carry no entities");

	return outcome;
}
