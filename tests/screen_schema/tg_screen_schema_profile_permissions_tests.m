#import "tg_screen_schema_profile_permissions_tests.h"
#import "TDLib.h"
#import "TGGroupPermissionTitle.h"

TGTestOutcome TGScreenSchemaProfilePermissionsTestEveryFlagHasTitle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSString *flag in [TDChatPermissions flagNames]) {
		NSString *title = TGGroupPermissionTitle(flag);
		TGTestExpectTrue(&outcome, title.length > 0, "every chat permission flag has a title");
	}
	TGTestExpectTrue(&outcome, TGGroupPermissionTitle(nil) == nil, "a missing flag has no title");
	TGTestExpectTrue(&outcome, TGGroupPermissionTitle(@"unknown_flag") == nil, "an unknown flag has no title");

	return outcome;
}
