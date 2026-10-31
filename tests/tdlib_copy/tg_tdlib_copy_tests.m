#import "tg_tdlib_copy_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

static TDAuthenticationCodeInfo *TGTDLibCopyTestCodeInfo(void) {
	return [TDAuthenticationCodeInfo objectWithJSON:TDFixtureJSON(@"authenticationCodeInfo", @{
		@"phone_number" : @"+100",
		@"timeout" : @60,
	})];
}

TGTestOutcome TGTDLibCopyTestWithScalarKeepsEveryOtherProperty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeInfo *original = TGTDLibCopyTestCodeInfo();
	TDAuthenticationCodeInfo *changed = [original withTimeout:120];
	TGTestExpectTrue(&outcome, changed != original,
		"a with-method must return a new object");
	TGTestExpectEqualInteger(&outcome, changed.timeout, 120,
		"the copy must carry the new timeout");
	TGTestExpectEqualInteger(&outcome, original.timeout, 60,
		"the original must keep its timeout");
	TGTestExpectTrue(&outcome, [changed.phoneNumber isEqualToString:@"+100"],
		"the copy must keep the phone number it was made from");
	TGTestExpectTrue(&outcome, [changed isKindOfClass:[TDAuthenticationCodeInfo class]],
		"the copy must be the same class as the original");

	return outcome;
}

TGTestOutcome TGTDLibCopyTestWithObjectReplacesOnlyThatProperty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeInfo *original = TGTDLibCopyTestCodeInfo();
	TDAuthenticationCodeTypeCall *call = [[TDAuthenticationCodeTypeCall alloc] init];
	TDAuthenticationCodeInfo *changed = [original withNextType:call];
	TGTestExpectTrue(&outcome, changed.nextType == call,
		"the copy must hold the object it was given");
	TGTestExpectTrue(&outcome, original.nextType == nil,
		"the original must not see the object given to the copy");
	TGTestExpectTrue(&outcome, changed.type == original.type,
		"an object property that was not replaced must stay the same object");
	TGTestExpectEqualInteger(&outcome, changed.timeout, original.timeout,
		"a scalar property that was not replaced must keep its value");

	TDAuthenticationCodeInfo *cleared = [changed withNextType:nil];
	TGTestExpectTrue(&outcome, cleared.nextType == nil,
		"a nil object must clear the property on the copy");
	TGTestExpectTrue(&outcome, changed.nextType == call,
		"clearing on the copy must not change the object it was made from");

	return outcome;
}

TGTestOutcome TGTDLibCopyTestWithBoolAndStringLeaveTheOriginalUnchanged(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBotCommand *original = [TDBotCommand objectWithJSON:TDFixtureJSON(@"botCommand", @{
		@"command" : @"start",
		@"description" : @"Start the bot",
		@"is_ephemeral" : @NO,
	})];
	TDBotCommand *ephemeral = [original withIsEphemeral:YES];
	TGTestExpectTrue(&outcome, ephemeral.isEphemeral,
		"the copy must carry the new bool");
	TGTestExpectTrue(&outcome, !original.isEphemeral,
		"the original must keep its bool");

	TDBotCommand *renamed = [ephemeral withCommand:@"help"];
	TGTestExpectTrue(&outcome, [renamed.command isEqualToString:@"help"],
		"the copy must carry the new string");
	TGTestExpectTrue(&outcome, [renamed.descriptionValue isEqualToString:@"Start the bot"],
		"a string that was not replaced must keep its value");
	TGTestExpectTrue(&outcome, [original.command isEqualToString:@"start"],
		"the original must keep its string");
	TGTestExpectTrue(&outcome, renamed.isEphemeral,
		"a bool carried through a string copy must keep its value");

	return outcome;
}
