#import "tg_screen_schema_migrated_screens_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGSeenByFields.h"
#import "TGLinkJoinHeader.h"
#import "../support/tg_flatten_message_fixture.h"
#import "TGStrings.h"
#import "TGStoryMessageFields.h"

TGTestOutcome TGScreenSchemaSeenByTestRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGSeenByUserId(@7) == 7, "a viewer's id is read as a number");
	TGTestExpectTrue(&outcome, [TGSeenByName(@"Alice") isEqualToString:@"Alice"], "a viewer's name is shown as it is");
	TGTestExpectTrue(&outcome, [TGSeenByName(nil) isEqualToString:@""], "a viewer without a name has an empty title");
	TGTestExpectTrue(&outcome, [TGSeenByTime(@0) isEqualToString:@""], "a viewer without a date has no time");
	TGTestExpectTrue(&outcome, TGSeenByTime(@1700000000).length > 0, "a viewer with a date shows a time");

	return outcome;
}

TGTestOutcome TGScreenSchemaLinkJoinsTestHeader(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGLinkJoinHeaderText(NO, 0, 0) == nil, "joins that have not loaded have no header");
	TGTestExpectTrue(&outcome, [TGLinkJoinHeaderText(YES, 0, 0) isEqualToString:TGStr_InviteLink_PeopleJoinedShortNone()],
		"a link nobody has used reads as no joins");
	NSString *latest = TGStr_InviteLink_JoinedShowingLatestFormat(3, 1);
	TGTestExpectTrue(&outcome, [TGLinkJoinHeaderText(YES, 1, 3) isEqualToString:latest],
		"a partial list says which joins are shown");
	NSString *total = TGStr_InviteLink_PeopleJoinedShort(1);
	TGTestExpectTrue(&outcome, [TGLinkJoinHeaderText(YES, 1, 1) isEqualToString:total],
		"a full list gives the total joins");

	return outcome;
}

TGTestOutcome TGScreenSchemaStoryMessagePickerTestRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessagePresentation *text = TGFlattenMessageFixturePresentation(@{ @"id" : @7, @"text" : @"Hello", @"date" : @0 });
	TGMessagePresentation *photo = TGFlattenMessageFixturePresentation(@{ @"kind" : @"messagePhoto" });
	TGTestExpectTrue(&outcome, [TGStoryMessagePreview(text) isEqualToString:@"Hello"], "a text message is previewed by its text");
	TGTestExpectTrue(&outcome, [TGStoryMessagePreview(photo) isEqualToString:TGStr_Message_Photo()],
		"a photo without text is previewed by its kind");

	TGMessagePresentation *captioned = TGFlattenMessageFixturePresentation(@{ @"kind" : @"messagePhoto", @"caption" : @"A caption" });
	TGTestExpectTrue(&outcome, [TGStoryMessagePreview(captioned) isEqualToString:@"A caption"],
		"a message without text is previewed by its caption");

	TGTestExpectTrue(&outcome, [TGStoryMessageStamp(text) isEqualToString:@""], "a message without a date has no stamp");
	TGMessagePresentation *dated = TGFlattenMessageFixturePresentation(@{ @"id" : @8, @"text" : @"Hi", @"date" : @1700000000 });
	TGTestExpectTrue(&outcome, TGStoryMessageStamp(dated).length > 0, "a message with a date shows a stamp");

	return outcome;
}
