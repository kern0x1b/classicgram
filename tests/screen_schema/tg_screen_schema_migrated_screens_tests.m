#import "tg_screen_schema_migrated_screens_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TDBusinessChatLink.h"
#import "TDError.h"
#import "TGChatLinksScreenBridge.h"
#import "TGChatLinksContent.h"
#import "TGSeenByDataSource.h"
#import "TGSeenByScreen.h"
#import "TGLinkJoinsDataSource.h"
#import "TGLinkJoinsScreen.h"
#import "TDChatInviteLinkMember.h"
#import "TGBotSearchScreenBridge.h"
#import "TGBotSearchContent.h"
#import "../support/tg_flatten_message_fixture.h"
#import "TGStoryMessagePickerDataSource.h"
#import "TGStoryMessagePickerScreen.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"

static TDBusinessChatLink *TGScreenSchemaChatLink(NSString *link, NSString *text, NSString *title) {
	NSMutableDictionary *json = [TDFixtureJSON(@"businessChatLink", @{ @"link" : link, @"title" : title, @"view_count" : @0 }) mutableCopy];
	if (text)
		json[@"text"] = TDFixtureJSON(@"formattedText", @{ @"text" : text, @"entities" : @[] });
	return [TDBusinessChatLink objectWithJSON:json];
}

TGTestOutcome TGScreenSchemaChatLinksTestScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatLinksScreenBridge *loading = [[TGChatLinksScreenBridge alloc] init];
	TGChatLinksContent *loadingContent = [loading content];
	TGTestExpectTrue(&outcome, loadingContent.isLoading && !loadingContent.loadFailed,
		"chat links that have not loaded are loading, not failed");

	TGChatLinksScreenBridge *failed = [[TGChatLinksScreenBridge alloc] init];
	failed.loaded = YES;
	failed.loadFailed = YES;
	TGChatLinksContent *failedContent = [failed content];
	TGTestExpectTrue(&outcome, !failedContent.isLoading && failedContent.loadFailed,
		"chat links that did not load are failed, not loading");

	TGChatLinksScreenBridge *fetched = [[TGChatLinksScreenBridge alloc] init];
	fetched.loader = ^(void (^completion)(NSArray<TDBusinessChatLink *> *links, TDError *error)) {
		completion(@[ TGScreenSchemaChatLink(@"t.me/+a", @"Hi", @""), TGScreenSchemaChatLink(@"t.me/+b", nil, @"") ], nil);
	};
	__block NSError *fetchError = nil;
	__block BOOL fetchDone = NO;
	[fetched loadWithCompletion:^(NSError *error) {
		fetchDone = YES;
		fetchError = error;
	}];
	TGTestExpectTrue(&outcome, fetchDone && fetchError == nil && fetched.loaded && ![[fetched content] isLoading],
		"a load that succeeds marks the chat links as loaded");
	TGTestExpectTrue(&outcome, [fetched content].linkRows.count == 2, "a load that succeeds lists every chat link");

	NSArray *links = @[ TGScreenSchemaChatLink(@"t.me/+a", @"Hi", @"") ];
	TGChatLinksScreenBridge *listed = [[TGChatLinksScreenBridge alloc] init];
	listed.links = links;
	listed.loaded = YES;
	NSArray *rows = [listed content].linkRows;
	id<TGChatLinksItem> row = rows.count ? rows[0] : nil;
	TGTestExpectTrue(&outcome, rows.count == 1, "each chat link is one row");
	TGTestExpectTrue(&outcome, [row.title isEqualToString:@"t.me/+a"],
		"a link with no title is named by its address");

	return outcome;
}

TGTestOutcome TGScreenSchemaChatLinksTestRemoveAndLimit(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *links = @[ TGScreenSchemaChatLink(@"t.me/+a", nil, @""), TGScreenSchemaChatLink(@"t.me/+b", nil, @"") ];
	TGChatLinksScreenBridge *source = [[TGChatLinksScreenBridge alloc] init];
	source.links = links;
	source.loaded = YES;
	source.linkLimit = 2;
	__block NSInteger created = 0;
	__block NSInteger refused = 0;
	source.onCreate = ^{
		created++;
	};
	source.onLimitReached = ^{
		refused++;
	};
	[source createLink];
	TGTestExpectTrue(&outcome, created == 0 && refused == 1,
		"a new link is refused once the link limit is reached");

	__block NSString *removed = nil;
	source.onDelete = ^(TDBusinessChatLink *link) {
		removed = link.link;
	};
	[source deleteLinkAt:0];
	TGTestExpectTrue(&outcome, source.links.count == 1, "deleting a link removes its row");
	TGTestExpectTrue(&outcome, [removed isEqualToString:@"t.me/+a"],
		"deleting reports the link that was removed");

	source.linkLimit = 5;
	[source createLink];
	TGTestExpectTrue(&outcome, created == 1, "a new link is offered while under the limit");

	__block NSInteger tapped = -1;
	source.onLinkTapped = ^(NSInteger index) {
		tapped = index;
	};
	[source selectItem:[source content].linkRows.firstObject];
	TGTestExpectTrue(&outcome, tapped == 0, "tapping a chat link reports its position");

	return outcome;
}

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

TGTestOutcome TGScreenSchemaBotSearchTestStates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGBotSearchScreenBridge *source = [[TGBotSearchScreenBridge alloc] init];
	TGTestExpectTrue(&outcome, [source content].footerText == nil && [source content].resultRows.count == 0,
		"a search that has not started shows no footer and no row");

	__block NSString *queried = nil;
	source.onQueryChanged = ^(NSString *text) {
		queried = text;
	};
	[source setQuery:@"bot"];
	TGTestExpectTrue(&outcome, [queried isEqualToString:@"bot"], "typing in the search passes the query on");

	source.state = TGBotSearchStateSearching;
	TGTestExpectTrue(&outcome, [source content].isSearching, "a lookup in flight is loading");

	source.state = TGBotSearchStateNotFound;
	TGTestExpectTrue(&outcome, [[source content].footerText isEqualToString:TGStr_ChatbotSetup_BotNotFoundStatus()],
		"a name with no account reads as not found");
	TGTestExpectTrue(&outcome, [source content].resultRows.count == 0, "no result row until a bot is found");

	source.state = TGBotSearchStateFound;
	source.resultUsername = @"helperbot";
	source.resultUserId = 9;
	source.resultName = @"Helper";
	NSArray *rows = [source content].resultRows;
	id<TGBotSearchItem> row = rows.count ? rows[0] : nil;
	TGTestExpectTrue(&outcome, [row.title isEqualToString:@"Helper"], "a found bot is named by its display name");

	__block int64_t picked = 0;
	source.onPick = ^(int64_t userId, NSString *name) {
		picked = userId;
	};
	[source selectItem:row];
	TGTestExpectTrue(&outcome, picked == 9, "tapping the found bot picks its user id");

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
