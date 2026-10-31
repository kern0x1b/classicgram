#import "tg_chat_list_name_lookup_tests.h"
#import "TDFixtures.h"
#import "../support/tg_client_test_double.h"
#import "../update_replay/tg_update_replay_harness.h"
#import "TDChat.h"
#import "TDError.h"
#import "TDUser.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatStore.h"
#import "TGClient+Private.h"

static const int64_t TGChatListNameLookupSenderId = 7000000009;
static const int64_t TGChatListNameLookupChatId = -300000009;

static NSDictionary *TGChatListNameLookupChatJSON(void) {
	NSDictionary *sender = TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @(TGChatListNameLookupSenderId) });
	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @1048576,
		@"chat_id" : @(TGChatListNameLookupChatId),
		@"sender_id" : sender,
		@"is_outgoing" : @NO,
	});
	return TDFixtureJSON(@"chat", @{
		@"id" : @(TGChatListNameLookupChatId),
		@"type" : TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @9 }),
		@"title" : @"Lookup group",
		@"last_message" : message,
	});
}

static NSDictionary *TGChatListNameLookupUserJSON(void) {
	return TDFixtureJSON(@"user", @{
		@"id" : @(TGChatListNameLookupSenderId),
		@"first_name" : @"Grace",
		@"last_name" : @"Hopper",
	});
}

static void TGChatListNameLookupPump(NSTimeInterval seconds) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:seconds];
	while ([deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
}

static TGClient *TGChatListNameLookupClient(TDChat **chatOut) {
	TGClient *client = TGReplayNewClient();
	TDError *decodeError = nil;
	TDChat *chat = [TDChat objectWithJSON:TGChatListNameLookupChatJSON() error:&decodeError];
	client.chatsById[@(chat.identifier)] = chat;
	if (chatOut)
		*chatOut = chat;
	return client;
}

static void (^TGChatListNameLookupAnswer(TGClient *client))(NSDictionary *) {
	return client.tgTestSentCompletions.firstObject;
}

TGTestOutcome TGChatListNameLookupTestFailedAnswerSchedulesNoRebuild(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	NSArray *chatsBefore = client.chats;

	[client previewTextForChat:chat];
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"previewing a group message from an unknown sender asks TDLib for that user once");

	TGChatListNameLookupAnswer(client)(TDFixtureJSON(@"error", @{ @"code" : @404, @"message" : @"User not found" }));
	TGChatListNameLookupPump(0.2);

	TGTestExpectTrue(&outcome, [client nameForUserId:TGChatListNameLookupSenderId] == nil,
		"a failed user lookup stores no name");
	TGTestExpectTrue(&outcome, client.chats == chatsBefore,
		"a failed user lookup does not rebuild the chat list, so the list cannot ask for the same user again");
	return outcome;
}

TGTestOutcome TGChatListNameLookupTestUndecodableUserSchedulesNoRebuild(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	NSArray *chatsBefore = client.chats;

	NSMutableDictionary *user = [TGChatListNameLookupUserJSON() mutableCopy];
	[user removeObjectForKey:@"is_contact"];
	TDError *decodeError = nil;
	TGTestExpectTrue(&outcome, [TDUser objectWithJSON:user error:&decodeError] == nil,
		"a user answer missing a required field does not decode");

	[client previewTextForChat:chat];
	TGChatListNameLookupAnswer(client)(user);
	TGChatListNameLookupPump(0.2);

	TGTestExpectTrue(&outcome, [client nameForUserId:TGChatListNameLookupSenderId] == nil,
		"an undecodable user answer stores no name");
	TGTestExpectTrue(&outcome, client.chats == chatsBefore,
		"an undecodable user answer does not rebuild the chat list");
	return outcome;
}

TGTestOutcome TGChatListNameLookupTestResolvedNameRebuildsTheChatList(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	NSArray *chatsBefore = client.chats;

	[client previewTextForChat:chat];
	TGChatListNameLookupAnswer(client)(TGChatListNameLookupUserJSON());
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (![client nameForUserId:TGChatListNameLookupSenderId] && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];

	TGTestExpectTrue(&outcome, [[client nameForUserId:TGChatListNameLookupSenderId] isEqualToString:@"Grace Hopper"],
		"a decodable user answer stores the sender's display name");
	TGTestExpectTrue(&outcome, client.chats != chatsBefore,
		"a decodable user answer rebuilds the chat list so the preview shows the sender");
	return outcome;
}
