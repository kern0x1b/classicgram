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
#import "TGClient+UpdateHandling.h"
#import "TGDecodeFault.h"
#import "TGStrings.h"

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

static NSDictionary *TGChatListNameLookupUndecodableUserJSON(void) {
	NSMutableDictionary *user = [TGChatListNameLookupUserJSON() mutableCopy];
	[user removeObjectForKey:@"is_contact"];
	return user;
}

static NSDictionary *TGChatListNameLookupFailedAnswerJSON(void) {
	return TDFixtureJSON(@"error", @{ @"code" : @404, @"message" : @"User not found" });
}

static NSDictionary *TGChatListNameLookupTypingUpdate(void) {
	return @{
		@"@type" : @"updateChatAction",
		@"chat_id" : @(TGChatListNameLookupChatId),
		@"sender_id" : @{ @"@type" : @"messageSenderUser", @"user_id" : @(TGChatListNameLookupSenderId) },
		@"action" : @{ @"@type" : @"chatActionTyping" },
	};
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

static BOOL TGChatListNameLookupShowsUnknownSender(NSString *preview) {
	return [preview hasPrefix:[TGStr_Contacts_UnknownName() stringByAppendingString:@": "]];
}

TGTestOutcome TGChatListNameLookupTestFailedAnswerSchedulesNoRebuild(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	NSArray *chatsBefore = client.chats;

	[client previewTextForChat:chat];
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"previewing a group message from an unknown sender asks TDLib for that user once");

	TGChatListNameLookupAnswer(client)(TGChatListNameLookupFailedAnswerJSON());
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

	TDError *decodeError = nil;
	TGTestExpectTrue(&outcome, [TDUser objectWithJSON:TGChatListNameLookupUndecodableUserJSON() error:&decodeError] == nil,
		"a user answer missing a required field does not decode");

	[TGDecodeFault clear];
	[client previewTextForChat:chat];
	TGChatListNameLookupAnswer(client)(TGChatListNameLookupUndecodableUserJSON());
	TGChatListNameLookupPump(0.2);

	TGTestExpectTrue(&outcome, [client nameForUserId:TGChatListNameLookupSenderId] == nil,
		"an undecodable user answer stores no name");
	TGTestExpectTrue(&outcome, client.chats == chatsBefore,
		"an undecodable user answer does not rebuild the chat list");
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 1,
		"an undecodable user answer is recorded as one decode fault");
	TGTestExpectTrue(&outcome, [[TGDecodeFault recentFaults].firstObject.typeName isEqualToString:@"TDUser"],
		"the recorded decode fault names the user type");
	[TGDecodeFault clear];
	return outcome;
}

TGTestOutcome TGChatListNameLookupTestUnresolvedUserIsAskedOnceAndShownAsUnknown(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	NSArray *chatsBefore = client.chats;

	[client previewTextForChat:chat];
	[client previewTextForChat:chat];
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"a second preview of the same sender while its lookup is pending does not ask TDLib again");
	TGTestExpectTrue(&outcome, !TGChatListNameLookupShowsUnknownSender([client previewTextForChat:chat]),
		"a sender whose lookup is still pending is not shown as unknown yet");

	TGChatListNameLookupAnswer(client)(TGChatListNameLookupFailedAnswerJSON());
	TGChatListNameLookupPump(0.2);

	NSString *preview = [client previewTextForChat:chat];
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"a sender whose lookup failed is not asked for again in the same cycle");
	TGTestExpectTrue(&outcome, TGChatListNameLookupShowsUnknownSender(preview),
		"a sender whose lookup failed is shown as an explicit unknown sender");
	TGTestExpectTrue(&outcome, client.chats == chatsBefore,
		"showing the unknown sender does not rebuild the chat list");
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
	TGTestExpectTrue(&outcome, [[client previewTextForChat:chat] hasPrefix:@"Grace Hopper: "],
		"the rebuilt preview names the sender");
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"a resolved sender is never asked for again");
	return outcome;
}

TGTestOutcome TGChatListNameLookupTestTypingFromUnknownUserAsksOnceAndNeverRebuildsTheList(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);

	[client handleUpdate:TGChatListNameLookupTypingUpdate()];
	NSArray *chatsAfterAction = client.chats;
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"a typing action from an unknown user asks TDLib for that user once");

	TGChatListNameLookupAnswer(client)(TGChatListNameLookupUndecodableUserJSON());
	TGChatListNameLookupPump(0.2);
	TGTestExpectTrue(&outcome, client.chats == chatsAfterAction,
		"an undecodable answer to a typing lookup does not rebuild the chat list");

	[client handleUpdate:TGChatListNameLookupTypingUpdate()];
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"a repeated typing action from the same unresolved user does not ask TDLib again");
	return outcome;
}

static void TGChatListNameLookupWaitForRequests(TGClient *client, NSUInteger count) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
	while (client.tgTestSentRequests.count < count && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
}

static void TGChatListNameLookupFailRequests(TGClient *client, NSUInteger requests) {
	for (NSUInteger attempt = 1; attempt <= requests; attempt++) {
		TGChatListNameLookupWaitForRequests(client, attempt);
		if (client.tgTestSentCompletions.count < attempt)
			return;
		void (^answer)(NSDictionary *) = client.tgTestSentCompletions[attempt - 1];
		answer(TGChatListNameLookupFailedAnswerJSON());
		TGChatListNameLookupPump(0.05);
	}
}

TGTestOutcome TGChatListNameLookupTestFailedLookupIsRetriedAtMostThreeTimes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	client.userNameRetryDelay = 0.01;

	[client previewTextForChat:chat];
	TGChatListNameLookupFailRequests(client, 4);
	TGChatListNameLookupPump(0.2);

	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 4,
		"a failed lookup is retried three times after its first attempt, and no more");
	TGTestExpectTrue(&outcome, TGChatListNameLookupShowsUnknownSender([client previewTextForChat:chat]),
		"a sender whose retries are used up is shown as an unknown sender");
	return outcome;
}

TGTestOutcome TGChatListNameLookupTestExhaustedLookupStaysExhaustedAcrossTheRegistryCap(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	client.userNameRetryDelay = 0.01;

	[client previewTextForChat:chat];
	TGChatListNameLookupFailRequests(client, 4);
	TGChatListNameLookupPump(0.1);

	for (int64_t userId = 1; userId <= 2001; userId++)
		client.usersById[@(userId)] = @"Filler";
	[client capUserRegistriesIfNeeded];
	[client previewTextForChat:chat];
	TGChatListNameLookupPump(0.2);

	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 4,
		"clearing the user registries does not restore a sender's retries within the session");
	return outcome;
}

TGTestOutcome TGChatListNameLookupTestRetryThatResolvesRebuildsTheListOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);
	client.userNameRetryDelay = 0.01;

	[client previewTextForChat:chat];
	TGChatListNameLookupWaitForRequests(client, 1);
	TGChatListNameLookupAnswer(client)(TGChatListNameLookupFailedAnswerJSON());
	TGChatListNameLookupWaitForRequests(client, 2);
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 2,
		"a failed lookup is retried once its delay has passed");
	NSArray *chatsBeforeRetryAnswer = client.chats;

	void (^retryAnswer)(NSDictionary *) = client.tgTestSentCompletions[1];
	retryAnswer(TGChatListNameLookupUserJSON());
	TGChatListNameLookupPump(0.2);

	TGTestExpectTrue(&outcome, [[client nameForUserId:TGChatListNameLookupSenderId] isEqualToString:@"Grace Hopper"],
		"a retry that gets a decodable answer stores the sender's display name");
	TGTestExpectTrue(&outcome, client.chats != chatsBeforeRetryAnswer,
		"a retry that resolves the name rebuilds the chat list");
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 2,
		"a resolved sender is not asked again");
	return outcome;
}

TGTestOutcome TGChatListNameLookupTestRegistryCapStartsANewCycle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *chat = nil;
	TGClient *client = TGChatListNameLookupClient(&chat);

	[client previewTextForChat:chat];
	TGChatListNameLookupAnswer(client)(TGChatListNameLookupFailedAnswerJSON());
	TGChatListNameLookupPump(0.2);
	[client previewTextForChat:chat];
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
		"an unresolved sender is not asked for again before the user registries are cleared");

	for (int64_t userId = 1; userId <= 2001; userId++)
		client.usersById[@(userId)] = @"Filler";
	[client capUserRegistriesIfNeeded];
	[client previewTextForChat:chat];
	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 2,
		"clearing the user registries starts a new cycle, so the unresolved sender is asked for again");
	return outcome;
}
