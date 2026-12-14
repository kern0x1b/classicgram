#import "tg_decode_object_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TDObject+Decode.h"
#import "TGDecodeFault.h"

static BOOL TGDecodeObjectTestMentions(NSString *text, NSString *fragment) {
	return [text rangeOfString:fragment].location != NSNotFound;
}

TGTestOutcome TGDecodeObjectTestCorrectMessageDecodesToItsTypedObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	TDMessage *message = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{}) error:&error];

	TGTestExpectTrue(&outcome, message != nil,
		"a complete message object decodes to a typed message");
	TGTestExpectTrue(&outcome, error == nil,
		"a complete message object decodes without an error");
	return outcome;
}

TGTestOutcome TGDecodeObjectTestMissingFieldIsRefusedAndNamed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *json = [TDFixtureJSON(@"message", @{}) mutableCopy];
	[json removeObjectForKey:@"is_outgoing"];
	TDError *error = nil;
	TDMessage *message = [TDMessage objectWithJSON:json error:&error];

	TGTestExpectTrue(&outcome, message == nil,
		"a message without a required field is refused instead of built with a guess");
	TGTestExpectTrue(&outcome, error != nil && TGDecodeObjectTestMentions(error.message, @"is_outgoing"),
		"the refusal names the missing field");
	return outcome;
}

TGTestOutcome TGDecodeObjectTestWrongTypedFieldIsRefusedAndNamed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	TDMessage *message = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{ @"is_outgoing" : @"yes" }) error:&error];

	TGTestExpectTrue(&outcome, message == nil,
		"a boolean field holding a string is refused");
	TGTestExpectTrue(&outcome, error != nil && TGDecodeObjectTestMentions(error.message, @"is_outgoing"),
		"the refusal names the field with the wrong type");
	TGTestExpectTrue(&outcome, error != nil && TGDecodeObjectTestMentions(error.message, @"boolean"),
		"the refusal says which type was expected");
	TGTestExpectTrue(&outcome, error != nil && TGDecodeObjectTestMentions(error.message, @"string"),
		"the refusal says which type arrived");
	return outcome;
}

TGTestOutcome TGDecodeObjectTestUnknownKindIsRefusedNotGuessed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	TDMessageContent *content = [TDMessageContent objectWithJSON:@{ @"@type" : @"noSuchMessageKind" } error:&error];

	TGTestExpectTrue(&outcome, content == nil,
		"a content kind this build does not know is refused, not decoded as a plain object");
	TGTestExpectTrue(&outcome, error != nil && TGDecodeObjectTestMentions(error.message, @"unsupported variant"),
		"the refusal says the variant is unsupported");
	return outcome;
}

TGTestOutcome TGDecodeObjectTestDecodeOfMissingFieldReachesTGDecodeFault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *json = [TDFixtureJSON(@"message", @{}) mutableCopy];
	[json removeObjectForKey:@"is_outgoing"];

	[TGDecodeFault clear];
	TDMessage *message = [TDMessage decodeJSON:json source:TGDecodeSourceUpdate];

	TGTestExpectTrue(&outcome, message == nil,
		"an undecodable object yields nothing to the caller");
	NSArray *faults = [TGDecodeFault recentFaults];
	TGTestExpectEqualInteger(&outcome, faults.count, 1,
		"the failure is recorded as one fault, not lost");
	TGDecodeFaultRecord *fault = faults.firstObject;
	TGTestExpectTrue(&outcome, [fault.typeName isEqualToString:@"TDMessage"],
		"the fault names the type that failed to decode");
	TGTestExpectTrue(&outcome, fault.source == TGDecodeSourceUpdate,
		"the fault names where the object came from");
	TGTestExpectTrue(&outcome, TGDecodeObjectTestMentions(fault.reason, @"is_outgoing"),
		"the fault carries the reason, which names the missing field");
	[TGDecodeFault clear];
	return outcome;
}
