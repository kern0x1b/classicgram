#import "tg_screen_schema_hidden_stories_tests.h"
#import <Foundation/Foundation.h>
#import "TGHiddenPosterFields.h"
#import "TGStrings.h"

TGTestOutcome TGScreenSchemaHiddenStoriesTestNames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGHiddenPosterName(@"Alice") isEqualToString:@"Alice"], "a named poster keeps its name");
	TGTestExpectTrue(&outcome, [TGHiddenPosterName(nil) isEqualToString:TGStr_User_DeletedAccount()],
		"a poster with no name reads as a deleted account, not as a blank row");
	TGTestExpectTrue(&outcome, TGHiddenPosterId(@55) == 55, "a poster's id is read as a number");

	return outcome;
}
