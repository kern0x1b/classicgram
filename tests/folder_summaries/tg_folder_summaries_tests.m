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

static NSDictionary *TGFolderSummariesDefinitionJSON(NSString *title) {
	return TDFixtureJSON(@"chatFolder", @{
			@"name" : TDFixtureJSON(@"chatFolderName", @{
					@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : title, @"entities" : @[] }),
					@"animate_custom_emoji" : @NO,
			}),
			@"icon" : TDFixtureJSON(@"chatFolderIcon", @{ @"name" : @"folder" }),
		});
}

static TDChatFolder *TGFolderSummariesDefinition(NSString *title) {
	return [TDChatFolder objectWithJSON:TGFolderSummariesDefinitionJSON(title)];
}

// A client that caches two folders, 11 ("kept") and 22 ("deleted"), with one chat in the store.
static TGClient *TGFolderSummariesSeededClient(TDChatFolder *kept, TDChatFolder *deleted, TDChat *chat) {
	TGClient *client = [[TGClient alloc] init];
	client.folders = @[
			@{ @"id" : @11, @"title" : @"kept" },
			@{ @"id" : @22, @"title" : @"deleted" },
	];
	client.folderDefinitionsById = [NSMutableDictionary dictionaryWithDictionary:@{
			@(11) : kept,
			@(22) : deleted,
	}];
	client.chatsById = [NSMutableDictionary dictionaryWithObject:chat forKey:@(-300000009)];
	return client;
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

	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @(-300000009),
			@"type" : TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @9 }),
			@"title" : @"One chat",
		})];
	TGTestExpectTrue(&outcome, chat != nil, "the seed chat decodes");

	TGClient *client = TGFolderSummariesSeededClient(keptDefinition, deletedDefinition, chat);

	NSArray *chatsBefore = client.chats;
	[client refreshFolderTagDefinitions];

	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 2,
			"both cached folders are fetched once");

	void (^raw)(NSDictionary *) = client.tgTestSentCompletions[1];
	raw(@{ @"@type" : @"error", @"code" : @404, @"message" : @"Not Found" });

	TGTestExpectTrue(&outcome, TGFolderSummariesWait(^BOOL{
			return client.tgTestSaveCachedFoldersCallCount == 1 && client.chats != chatsBefore;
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

	// An error that is not a 404 changes nothing and saves nothing.
	// The answers are decoded in order on one serial queue, so the answer for folder 11
	// (a success that rebuilds the chat list) is the marker: once it has landed, the
	// answer for folder 22 before it has been handled too.
	TGClient *otherError = TGFolderSummariesSeededClient(keptDefinition, deletedDefinition, chat);
	NSArray *otherErrorChats = otherError.chats;
	[otherError refreshFolderTagDefinitions];
	TGTestExpectEqualInteger(&outcome, otherError.tgTestSentRequests.count, 2,
			"a non-404 case: both cached folders are fetched once");

	void (^otherRaw)(NSDictionary *) = otherError.tgTestSentCompletions[1];
	otherRaw(@{ @"@type" : @"error", @"code" : @500, @"message" : @"Internal Server Error" });
	void (^otherKeptRaw)(NSDictionary *) = otherError.tgTestSentCompletions[0];
	otherKeptRaw(TGFolderSummariesDefinitionJSON(@"kept"));

	TGTestExpectTrue(&outcome, TGFolderSummariesWait(^BOOL{
			return otherError.chats != otherErrorChats;
		}), "a non-404 case: the marker answer for folder 11 is handled");
	TGTestExpectTrue(&outcome, otherError.folders.count == 2 && [otherError.folders[1][@"id"] isEqual:@22],
			"a failure that is not a 404 keeps every cached folder in its place");
	TGTestExpectTrue(&outcome, otherError.folderDefinitionsById[@(22)] != nil,
			"a failure that is not a 404 keeps the folder's definition");
	TGTestExpectEqualInteger(&outcome, otherError.tgTestSaveCachedFoldersCallCount, 0,
			"a failure that is not a 404 saves nothing");

	// A 404 for a folder that already left the list saves nothing.
	TGClient *alreadyGone = TGFolderSummariesSeededClient(keptDefinition, deletedDefinition, chat);
	NSArray *alreadyGoneChats = alreadyGone.chats;
	[alreadyGone refreshFolderTagDefinitions];
	TGTestExpectEqualInteger(&outcome, alreadyGone.tgTestSentRequests.count, 2,
			"an already-removed case: both cached folders are fetched once");

	// The folder leaves the list before its late answer arrives.
	alreadyGone.folders = @[ @{ @"id" : @11, @"title" : @"kept" } ];
	void (^goneRaw)(NSDictionary *) = alreadyGone.tgTestSentCompletions[1];
	goneRaw(@{ @"@type" : @"error", @"code" : @404, @"message" : @"Not Found" });
	void (^goneKeptRaw)(NSDictionary *) = alreadyGone.tgTestSentCompletions[0];
	goneKeptRaw(TGFolderSummariesDefinitionJSON(@"kept"));

	TGTestExpectTrue(&outcome, TGFolderSummariesWait(^BOOL{
			return alreadyGone.chats != alreadyGoneChats;
		}), "an already-removed case: the marker answer for folder 11 is handled");
	TGTestExpectEqualInteger(&outcome, alreadyGone.tgTestSaveCachedFoldersCallCount, 0,
			"a 404 for a folder that is no longer listed saves nothing");
	TGTestExpectTrue(&outcome, alreadyGone.folders.count == 1 && [alreadyGone.folders[0][@"id"] isEqual:@11],
			"a 404 for a folder that is no longer listed keeps the list as it is");

	return outcome;
}
