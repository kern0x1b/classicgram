#import "tg_screen_schema_migrated_screens_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGSeenByDataSource.h"
#import "TGSeenByScreen.h"
#import "TGLinkJoinsDataSource.h"
#import "TGLinkJoinsScreen.h"
#import "TDChatInviteLinkMember.h"
#import "../support/tg_flatten_message_fixture.h"
#import "TGStoryMessagePickerDataSource.h"
#import "TGStoryMessagePickerScreen.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"

TGTestOutcome TGScreenSchemaSeenByTestRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGSeenByDataSource *loading = [[TGSeenByDataSource alloc] init];
	loading.viewers = @[];
	TGTableScreen *screen = TGSeenByScreenBuild(loading);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:TGStr_Chat_SeenBy()],
		"the seen by screen is titled with the official title");
	TGTestExpectTrue(&outcome, [loading isLoading], "seen by that has not loaded is loading");

	NSArray *viewers = @[ @{ @"id" : @7, @"name" : @"Alice", @"date" : @0 }, @{ @"id" : @8, @"name" : @"Bob", @"date" : @0 } ];
	TGSeenByDataSource *shown = [[TGSeenByDataSource alloc] init];
	shown.viewers = viewers;
	shown.loaded = YES;
	TGTestExpectTrue(&outcome, [shown viewerRows].count == 2, "each viewer is one row");
	TGTestExpectTrue(&outcome, [shown statusText] == nil, "viewers shown leave no status footer");

	TGSeenByDataSource *empty = [[TGSeenByDataSource alloc] init];
	empty.viewers = @[];
	empty.loaded = YES;
	TGTestExpectTrue(&outcome, [empty viewerRows].count == 0, "no viewers means no rows");

	return outcome;
}

TGTestOutcome TGScreenSchemaLinkJoinsTestHeader(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGLinkJoinsDataSource *source = [[TGLinkJoinsDataSource alloc] init];
	source.members = @[];
	TGTableScreen *screen = TGLinkJoinsScreenBuild(source);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:TGStr_InviteLink_JoinedListTitle()],
		"the joins screen is titled with the official title");
	TGTestExpectTrue(&outcome, [source headerText] == nil, "joins that have not loaded have no header");

	source.loaded = YES;
	TGTestExpectTrue(&outcome, [[source headerText] isEqualToString:TGStr_InviteLink_PeopleJoinedShortNone()],
		"a link nobody has used reads as no joins");

	NSArray *members = @[ [[TDChatInviteLinkMember alloc] initWithUserId:7 joinedChatDate:0 viaChatFolderInviteLink:NO approverUserId:0] ];
	source.members = members;
	source.total = 3;
	NSString *latest = TGStr_InviteLink_JoinedShowingLatestFormat(3, 1);
	TGTestExpectTrue(&outcome, [[source headerText] isEqualToString:latest],
		"a partial list says which joins are shown");

	source.total = 1;
	NSString *total = TGStr_InviteLink_PeopleJoinedShort(1);
	TGTestExpectTrue(&outcome, [[source headerText] isEqualToString:total],
		"a full list gives the total joins");

	TGTestExpectTrue(&outcome, [source canLoadMore], "a list that is not exhausted can load more");
	source.exhausted = YES;
	TGTestExpectTrue(&outcome, ![source canLoadMore], "an exhausted list stops loading more");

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
