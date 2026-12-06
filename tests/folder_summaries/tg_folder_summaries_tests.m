#import "tg_folder_summaries_tests.h"
#import "../../src/TDLibClient/TGFolderSummaries.h"
#import "TDFixtures.h"
#import "../support/tg_client_test_double.h"
#import "TDChat.h"
#import "TDChatFolder.h"
#import "TGClient+ChatList.h"
#import "TGClient+Private.h"

static BOOL TGFolderSummariesWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static TDChatFolder *TGFolderSummariesDefinition(NSString *title) {
	return [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{
			@"name" : TDFixtureJSON(@"chatFolderName", @{
					@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : title, @"entities" : @[] }),
					@"animate_custom_emoji" : @NO,
			}),
			@"icon" : TDFixtureJSON(@"chatFolderIcon", @{ @"name" : @"folder" }),
		})];
}

TGTestOutcome TGFolderSummariesTestARemovedFolderLeavesTheOthersInOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *summaries = @[
			@{@"id": @1, @"title": @"a"},
			@{@"id": @2, @"title": @"b"},
			@{@"id": @3, @"title": @"c"},
	];

	NSArray *withoutTwo = TGFolderSummariesRemovingId(summaries, @2);
	TGTestExpectTrue(&outcome, withoutTwo.count == 2,
			"removing folder 2 leaves two summaries");
	TGTestExpectTrue(&outcome, [withoutTwo[0][@"id"] isEqual:@1] && [withoutTwo[1][@"id"] isEqual:@3],
			"the remaining summaries keep their original order: 1 then 3");

	NSArray *withoutNine = TGFolderSummariesRemovingId(summaries, @9);
	TGTestExpectTrue(&outcome, withoutNine.count == 3,
			"removing a folder that is not in the list leaves it unchanged");

	NSArray *fromNil = TGFolderSummariesRemovingId(nil, @1);
	TGTestExpectTrue(&outcome, fromNil.count == 0,
			"a nil summaries array yields an empty array");

	return outcome;
}

TGTestOutcome TGFolderSummariesTestBDeletedFolderDefinitionIsDroppedFromTheStores(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *keptDefinition = TGFolderSummariesDefinition(@"kept");
	TDChatFolder *deletedDefinition = TGFolderSummariesDefinition(@"deleted");
	TGTestExpectTrue(&outcome, keptDefinition != nil && deletedDefinition != nil,
			"the seed folder definitions decode");

	TGClient *client = [[TGClient alloc] init];
	client.folders = @[
			@{ @"id" : @11, @"title" : @"kept" },
			@{ @"id" : @22, @"title" : @"deleted" },
	];
	client.folderDefinitionsById = [NSMutableDictionary dictionaryWithDictionary:@{
			@(11) : keptDefinition,
			@(22) : deletedDefinition,
	}];

	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @(-300000009),
			@"type" : TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @9 }),
			@"title" : @"One chat",
		})];
	TGTestExpectTrue(&outcome, chat != nil, "the seed chat decodes");
	client.chatsById = [NSMutableDictionary dictionaryWithObject:chat forKey:@(-300000009)];

	NSArray *chatsBefore = client.chats;
	[client refreshFolderTagDefinitions];

	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 2,
			"both cached folders are fetched once");

	void (^raw)(NSDictionary *) = client.tgTestSentCompletions[1];
	raw(@{ @"@type" : @"error", @"code" : @404, @"message" : @"Not Found" });

	TGTestExpectTrue(&outcome, TGFolderSummariesWait(^BOOL{
			return client.tgTestSaveCachedFoldersCallCount == 1 && client.chats.count == 1;
		}), "the 404 answer is delivered and the client saves and rebuilds");

	TGTestExpectTrue(&outcome, client.folders.count == 1 && [client.folders[0][@"id"] isEqual:@11],
			"the deleted folder is dropped from the cached summaries and the other one keeps its place");
	TGTestExpectTrue(&outcome, client.folderDefinitionsById[@(22)] == nil,
			"the deleted folder's definition is dropped from the definitions store");
	TGTestExpectTrue(&outcome, client.folderDefinitionsById[@(11)] != nil,
			"the kept folder's definition is untouched");
	TGTestExpectEqualInteger(&outcome, client.tgTestSaveCachedFoldersCallCount, 1,
			"the folder cache is saved exactly once");
	TGTestExpectTrue(&outcome, client.chats != chatsBefore,
			"the chat list is rebuilt after the deletion");

	return outcome;
}