#import "tg_screen_schema_age_verification_tests.h"
#import <Foundation/Foundation.h>
#import "TGAgeVerificationDataSource.h"
#import "TGAgeVerificationContent.h"

static TGAgeVerificationDataSource *TGScreenSchemaAgeVerificationSource(BOOL hasBot) {
	TGAgeVerificationDataSource *source = [[TGAgeVerificationDataSource alloc] init];
	source.botUsername = hasBot ? @"age_verification_bot" : @"";
	source.minAge = 18;
	return source;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGAgeVerificationContent *content = [TGScreenSchemaAgeVerificationSource(YES) content];
	TGTestExpectEqualInteger(&outcome, content.minAge, 18, "the footer count is the minimum age from the source");
	TGTestExpectTrue(&outcome, content.hasBotUsername, "a bot username shows the verify row");

	return outcome;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestMinimumAge(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGAgeVerificationDataSource *source = TGScreenSchemaAgeVerificationSource(YES);
	source.minAge = 21;
	TGTestExpectEqualInteger(&outcome, [source content].minAge, 21,
		"the footer states the minimum age the source gives, not a fixed one");

	return outcome;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestHiddenWithoutBot(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGAgeVerificationContent *content = [TGScreenSchemaAgeVerificationSource(NO) content];
	TGTestExpectTrue(&outcome, !content.hasBotUsername,
		"without a bot username there is no verify row");

	return outcome;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestVerifyRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGAgeVerificationDataSource *source = TGScreenSchemaAgeVerificationSource(YES);
	NSMutableArray *calls = [NSMutableArray array];
	source.onVerify = ^(NSString *username) {
		[calls addObject:username];
	};
	[source verifyPressed];
	[source verifyPressed];
	TGTestExpectTrue(&outcome, ([calls isEqualToArray:@[ @"age_verification_bot", @"age_verification_bot" ]]),
		"each press of the verify row asks the source to verify");

	TGAgeVerificationDataSource *noBot = TGScreenSchemaAgeVerificationSource(NO);
	__block NSInteger blocked = 0;
	noBot.onVerify = ^(NSString *username) {
		blocked++;
	};
	[noBot verifyPressed];
	TGTestExpectEqualInteger(&outcome, blocked, 0,
		"without a bot username the verify row does not route");

	return outcome;
}
