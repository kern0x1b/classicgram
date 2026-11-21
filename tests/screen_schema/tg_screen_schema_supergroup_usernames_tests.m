#import "tg_screen_schema_supergroup_usernames_tests.h"
#import <Foundation/Foundation.h>
#import "TGSupergroupUsernameFields.h"

TGTestOutcome TGScreenSchemaSupergroupUsernamesTestActiveShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGSupergroupUsernameHandle(@"ada") isEqualToString:@"@ada"], "an active username is shown with its at sign");
	TGTestExpectTrue(&outcome, [TGSupergroupUsernameHandle(@"bob") isEqualToString:@"@bob"], "each active username is shown with its at sign");
	TGTestExpectTrue(&outcome, [TGSupergroupUsernameDetail(@YES) isEqualToString:@"Public Link"],
		"the editable username keeps the Public Link badge as its detail");
	return outcome;
}

TGTestOutcome TGScreenSchemaSupergroupUsernamesTestDisabledSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGSupergroupUsernameHandle(@"old") isEqualToString:@"@old"],
		"a disabled username is shown with its at sign");
	TGTestExpectTrue(&outcome, TGSupergroupUsernameDetail(@NO) == nil,
		"a username that is not the editable one has no detail");
	return outcome;
}

TGTestOutcome TGScreenSchemaSupergroupUsernamesTestRowsRun(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGSupergroupUsernameHandle(nil) isEqualToString:@""],
		"a missing username has an empty handle");
	TGTestExpectTrue(&outcome, TGSupergroupUsernameDetail(nil) == nil,
		"a missing editable flag has no detail");
	return outcome;
}
