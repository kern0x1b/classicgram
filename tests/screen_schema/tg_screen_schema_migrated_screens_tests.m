#import "tg_screen_schema_migrated_screens_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGSeenByFields.h"
#import "TGLinkJoinHeader.h"
#import "../support/tg_flatten_message_fixture.h"
#import "TGStoryMessagePickerDataSource.h"
#import "TGStoryMessagePickerScreen.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"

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

	TGStoryMessagePickerDataSource *loading = [[TGStoryMessagePickerDataSource alloc] init];
	loading.chatTitle = @"Chat";
	TGTableScreen *screen = TGStoryMessagePickerScreenBuild(loading);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Chat"],
		"the story message picker is titled with the chat's title");
	TGTestExpectTrue(&outcome, [loading isLoading], "messages that have not loaded are loading");

	NSArray *messages = @[
		TGFlattenMessageFixturePresentation(@{ @"id" : @7, @"text" : @"Hello", @"date" : @0 }),
		TGFlattenMessageFixturePresentation(@{ @"kind" : @"messagePhoto" }),
	];
	TGStoryMessagePickerDataSource *listed = [[TGStoryMessagePickerDataSource alloc] init];
	listed.messages = messages;
	listed.loaded = YES;
	NSArray *rows = [listed messageRows];
	TGTestExpectTrue(&outcome, ![listed isLoading], "loaded messages are no longer loading");
	TGTestExpectTrue(&outcome, rows.count == 2, "each message is one row");
	TGTableRow *text = rows.count > 0 ? rows[0] : nil;
	TGTableRow *photo = rows.count > 1 ? rows[1] : nil;
	TGTestExpectTrue(&outcome, text.titleLines == 2 && photo.titleLines == 2,
		"each message previews over two title lines, as the old cell did");
	TGTestExpectTrue(&outcome, [text.title isEqualToString:@"Hello"], "a text message is previewed by its text");
	TGTestExpectTrue(&outcome, [photo.title isEqualToString:TGStr_Message_Photo()],
		"a photo without text is previewed by its kind");

	__block int64_t picked = 0;
	listed.onPick = ^(int64_t messageId) {
		picked = messageId;
	};
	if (text.action)
		text.action();
	TGTestExpectTrue(&outcome, picked == 7, "tapping a message picks its id");

	return outcome;
}
