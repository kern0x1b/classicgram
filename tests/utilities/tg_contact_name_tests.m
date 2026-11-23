#import "tg_contact_name_tests.h"
#import "TDFixtures.h"
#import "../../src/Utilities/TGContactName.h"
#import "TDUser.h"
#import "TGStrings.h"
#import <Foundation/Foundation.h>

static TDUser *TGContactNameTestUser(NSDictionary *fields) {
	NSMutableDictionary *json = [TDFixtureJSON(@"user", @{
		@"id" : @1}) mutableCopy];
	[json addEntriesFromDictionary:fields];
	return [TDUser objectWithJSON:json];
}

TGTestOutcome TGContactNameTestFullFirstAndLastName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *u = TGContactNameTestUser(@{
		@"first_name" : @"John",
		@"last_name" : @"Doe",
	});

	TGTestExpectTrue(&outcome, [TGContactName(u) isEqualToString:@"John Doe"],
			"first and last name present must join as first, space, last");

	return outcome;
}

TGTestOutcome TGContactNameTestFirstNameOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *u = TGContactNameTestUser(@{
		@"first_name" : @"John",
	});

	TGTestExpectTrue(&outcome, [TGContactName(u) isEqualToString:@"John"],
			"a missing last name must not leave a trailing space after the first name");

	return outcome;
}

TGTestOutcome TGContactNameTestLastNameOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *u = TGContactNameTestUser(@{
		@"last_name" : @"Doe",
	});

	TGTestExpectTrue(&outcome, [TGContactName(u) isEqualToString:@"Doe"],
			"a missing first name must not leave a leading space before the last name");

	return outcome;
}

TGTestOutcome TGContactNameTestBlankNameFallsThroughToUsername(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *u = TGContactNameTestUser(@{
		@"first_name" : @"",
		@"last_name" : @"",
		@"usernames" : TDFixtureJSON(@"usernames", @{ @"active_usernames" : @[ @"alice" ]}),
	});

	TGTestExpectTrue(&outcome, [TGContactName(u) isEqualToString:@"@alice"],
			"a blank first and last name must fall through to the @username");

	TDUser *withoutNameKeys = TGContactNameTestUser(@{
		@"usernames" : TDFixtureJSON(@"usernames", @{ @"active_usernames" : @[ @"bob" ]}),
	});

	TGTestExpectTrue(&outcome, [TGContactName(withoutNameKeys) isEqualToString:@"@bob"],
			"missing first and last name keys entirely must also fall through to the @username");

	return outcome;
}

TGTestOutcome TGContactNameTestBlankNameAndUsernameFallsThroughToPhone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *u = TGContactNameTestUser(@{
		@"usernames" : TDFixtureJSON(@"usernames", @{ @"active_usernames" : @[]}),
		@"phone_number" : @"+15551234567",
	});

	TGTestExpectTrue(&outcome, [TGContactName(u) isEqualToString:@"+15551234567"],
			"a blank name and blank username must fall through to the raw phone number");

	return outcome;
}

TGTestOutcome TGContactNameTestEverythingMissingReturnsUnknownName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *u = TGContactNameTestUser(@{});

	TGTestExpectTrue(&outcome, [TGContactName(u) isEqualToString:TGStr_Contacts_UnknownName()],
		"a user with no name, username or phone must fall through to the declared unknown name");

	return outcome;
}

TGTestOutcome TGContactStringTestReturnsEmptyForMissingOrWrongTypeKey(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *u = @{
		@"phone" : @"+15551234567",
		@"username" : @99,
	};

	TGTestExpectTrue(&outcome, [TGContactString(u, @"phone") isEqualToString:@"+15551234567"],
			"a present string key must be returned verbatim");
	TGTestExpectTrue(&outcome, [TGContactString(u, @"missing_key") isEqualToString:@""],
			"a key absent from the dictionary must resolve to an empty string");
	TGTestExpectTrue(&outcome, [TGContactString(u, @"username") isEqualToString:@""],
			"a key present but holding a non-string value must resolve to an empty string");

	return outcome;
}
