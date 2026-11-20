#import "tg_screen_schema_account_usernames_tests.h"
#import <Foundation/Foundation.h>
#import "TGAccountUsernameFields.h"
#import "TGSectionHeaderTitle.h"
#import "TGStrings.h"

TGTestOutcome TGScreenSchemaAccountUsernamesTestActiveShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGUsernameName(@"ada") isEqualToString:@"ada"],
		"an active username is read as it is");
	TGTestExpectTrue(&outcome, [TGUsernameName(nil) length] == 0,
		"a missing username has no name");
	TGTestExpectTrue(&outcome, [TGUsernameHandle(@"ada") isEqualToString:@"@ada"],
		"an active username is shown with its at sign");
	TGTestExpectTrue(&outcome, [TGUsernameActiveHeader(2) isEqualToString:TGSectionHeaderTitle(TGStr_Username_SectionActive(), 2)],
		"the active header counts the active usernames");
	return outcome;
}

TGTestOutcome TGScreenSchemaAccountUsernamesTestDisabledSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGUsernameName(@"old") isEqualToString:@"old"],
		"a disabled username is read as it is");
	TGTestExpectTrue(&outcome, [TGUsernameHandle(@"old") isEqualToString:@"@old"],
		"a disabled username is shown with its at sign");
	TGTestExpectTrue(&outcome, [TGUsernameDisabledHeader(1) isEqualToString:TGSectionHeaderTitle(TGStr_Username_SectionDisabled(), 1)],
		"the disabled header counts the disabled usernames");
	return outcome;
}

TGTestOutcome TGScreenSchemaAccountUsernamesTestRowsRun(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray *titles = [NSMutableArray array];
	for (NSString *name in @[ @"ada", @"bob" ])
		[titles addObject:TGUsernameHandle(TGUsernameName(name))];
	TGTestExpectTrue(&outcome, [[titles componentsJoinedByString:@","] isEqualToString:@"@ada,@bob"],
		"rows keep the model order and show each username as a handle");
	return outcome;
}
