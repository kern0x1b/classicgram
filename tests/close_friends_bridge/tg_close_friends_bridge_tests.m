#import "tg_close_friends_bridge_tests.h"

#import "TDFixtures.h"
#import "../support/tg_client_test_double.h"
#import "TGCloseFriendsScreenBridge.h"
#import "TGCloseFriendsStatus.h"

typedef NSDictionary *(^TGCloseFriendsBridgeReply)(NSDictionary *request);

static BOOL TGCloseFriendsBridgeWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static NSUInteger TGCloseFriendsBridgePending(TGClient *client, NSString *type) {
	NSUInteger pending = 0;
	for (NSUInteger index = 0; index < client.tgTestSentRequests.count; index++) {
		if ([client.tgTestSentRequests[index][@"@type"] isEqualToString:type] && client.tgTestSentCompletions[index] != [NSNull null])
			pending++;
	}
	return pending;
}

static void TGCloseFriendsBridgeAnswer(TGClient *client, NSString *type, long long userId, NSDictionary *answer) {
	for (NSUInteger index = 0; index < client.tgTestSentRequests.count; index++) {
		NSDictionary *request = client.tgTestSentRequests[index];
		id completion = client.tgTestSentCompletions[index];
		if (completion == [NSNull null] || ![request[@"@type"] isEqualToString:type])
			continue;
		if (userId && [request[@"user_id"] longLongValue] != userId)
			continue;
		client.tgTestSentCompletions[index] = [NSNull null];
		((void (^)(NSDictionary *))completion)(answer);
		return;
	}
}

static void TGCloseFriendsBridgeServeUntil(TGClient *client, NSMutableArray *results, TGCloseFriendsBridgeReply reply) {
	TGCloseFriendsBridgeWait(^BOOL{
		for (NSUInteger index = 0; index < client.tgTestSentRequests.count; index++) {
			id completion = client.tgTestSentCompletions[index];
			NSDictionary *answer = completion == [NSNull null] ? nil : reply(client.tgTestSentRequests[index]);
			if (!answer)
				continue;
			client.tgTestSentCompletions[index] = [NSNull null];
			((void (^)(NSDictionary *))completion)(answer);
		}
		return results.count > 0;
	});
}

static void TGCloseFriendsBridgeLoad(TGCloseFriendsScreenBridge *bridge, NSMutableArray *results) {
	[bridge loadWithCompletion:^(NSError *error) {
		[results addObject:error ?: (id)[NSNull null]];
	}];
}

static NSDictionary *TGCloseFriendsBridgeUserList(NSArray *userIds) {
	return TDFixtureJSON(@"users", @{ @"user_ids" : userIds, @"total_count" : @(userIds.count) });
}

static NSDictionary *TGCloseFriendsBridgeNotFound(void) {
	return TDFixtureJSON(@"error", @{ @"code" : @404, @"message" : @"Not found" });
}

static NSDictionary *TGCloseFriendsBridgeFailure(void) {
	return TDFixtureJSON(@"error", @{ @"code" : @500, @"message" : @"Internal" });
}

static TGCloseFriendsBridgeReply TGCloseFriendsBridgeAnswers(NSArray *contactIds, NSArray *closeIds, BOOL closeFails, long long closeNotFoundUserId) {
	__block BOOL closeAnswered = NO;
	return [^NSDictionary *(NSDictionary *request) {
		NSString *type = request[@"@type"];
		if ([type isEqualToString:@"getContacts"])
			return TGCloseFriendsBridgeUserList(contactIds);
		if ([type isEqualToString:@"getCloseFriends"]) {
			closeAnswered = YES;
			return closeFails ? TGCloseFriendsBridgeFailure() : TGCloseFriendsBridgeUserList(closeIds);
		}
		if ([type isEqualToString:@"getUser"]) {
			long long userId = [request[@"user_id"] longLongValue];
			if (closeAnswered && userId == closeNotFoundUserId)
				return TGCloseFriendsBridgeNotFound();
			return TDFixtureJSON(@"user", @{ @"id" : @(userId) });
		}
		return nil;
	} copy];
}

static void TGCloseFriendsBridgeAnswerRealContactsLoad(TGClient *client) {
	TGCloseFriendsBridgeAnswer(client, @"getContacts", 0, TGCloseFriendsBridgeUserList(@[ @1, @2 ]));
	TGCloseFriendsBridgeWait(^BOOL{ return TGCloseFriendsBridgePending(client, @"getUser") == 2; });
	TGCloseFriendsBridgeAnswer(client, @"getUser", 1, TDFixtureJSON(@"user", @{ @"id" : @1 }));
	TGCloseFriendsBridgeAnswer(client, @"getUser", 2, TDFixtureJSON(@"user", @{ @"id" : @2 }));
	TGCloseFriendsBridgeWait(^BOOL{ return TGCloseFriendsBridgePending(client, @"getCloseFriends") == 1; });
	TGCloseFriendsBridgeAnswer(client, @"getCloseFriends", 0, TGCloseFriendsBridgeUserList(@[ @2 ]));
	TGCloseFriendsBridgeWait(^BOOL{ return TGCloseFriendsBridgePending(client, @"getUser") == 1; });
	TGCloseFriendsBridgeAnswer(client, @"getUser", 2, TDFixtureJSON(@"user", @{ @"id" : @2 }));
}

TGTestOutcome TGCloseFriendsBridgeTestEverySuccessfulAnswerFinishesTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	client.contactWaiters = [NSMutableArray array];
	TGCloseFriendsScreenBridge *bridge = [[TGCloseFriendsScreenBridge alloc] init];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeServeUntil(client, results, TGCloseFriendsBridgeAnswers(@[ @1, @2, @3 ], @[ @1, @3 ], NO, 0));
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "every successful answer completes the load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isEqual:[NSNull null]], "a load whose answers are all ok completes without an error");
	TGTestExpectTrue(&outcome, [[bridge captionText] isEqualToString:TGCloseFriendsFooterText(YES, NO, 2)], "a load whose answers are all ok ends with the finished caption");
	TGTestExpectEqualInteger(&outcome, bridge.content.items.count, 3, "the rows are the whole contact list");
	TGTestExpectTrue(&outcome, [bridge.content.items[0] selected] && ![bridge.content.items[1] selected] && [bridge.content.items[2] selected],
			"the rows for the close friends are checked and the others are not");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestA404ForACloseFriendFailsTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	client.contactWaiters = [NSMutableArray array];
	TGCloseFriendsScreenBridge *bridge = [[TGCloseFriendsScreenBridge alloc] init];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeServeUntil(client, results, TGCloseFriendsBridgeAnswers(@[ @1, @2, @3 ], @[ @1, @3 ], NO, 3));
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "a 404 on a close friend completes the load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isKindOfClass:NSError.class], "a 404 on a close friend completes the load with an error");
	TGTestExpectTrue(&outcome, [[bridge captionText] isEqualToString:TGCloseFriendsFooterText(YES, YES, 0)], "a 404 on a close friend ends the load failed");
	TGTestExpectEqualInteger(&outcome, bridge.content.items.count, 0, "a failed load publishes no rows");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestAnEmptyCloseListFinishesTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	client.contactWaiters = [NSMutableArray array];
	TGCloseFriendsScreenBridge *bridge = [[TGCloseFriendsScreenBridge alloc] init];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeServeUntil(client, results, TGCloseFriendsBridgeAnswers(@[ @1, @2, @3 ], @[], NO, 0));
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "an empty close list completes the load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isEqual:[NSNull null]], "an empty close list completes without an error");
	TGTestExpectTrue(&outcome, [[bridge captionText] isEqualToString:TGCloseFriendsFooterText(YES, NO, 0)], "an empty close list ends with the finished caption");
	TGTestExpectEqualInteger(&outcome, bridge.content.items.count, 3, "an empty close list still shows every contact");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestAFailedCloseListFailsTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	client.contactWaiters = [NSMutableArray array];
	TGCloseFriendsScreenBridge *bridge = [[TGCloseFriendsScreenBridge alloc] init];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeServeUntil(client, results, TGCloseFriendsBridgeAnswers(@[ @1, @2 ], @[], YES, 0));
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "a failed close list completes the load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isKindOfClass:NSError.class], "a failed close list completes the load with an error");
	TGTestExpectTrue(&outcome, [[bridge captionText] isEqualToString:TGCloseFriendsFooterText(YES, YES, 0)], "a failed close list ends the load failed");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestTheRealContactsLoadFinishesWithItsCaption(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	client.contactWaiters = [NSMutableArray array];
	TGCloseFriendsScreenBridge *bridge = [[TGCloseFriendsScreenBridge alloc] init];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeAnswerRealContactsLoad(client);
	TGCloseFriendsBridgeWait(^BOOL{ return results.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "the real contacts load completes exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isEqual:[NSNull null]], "the real contacts load completes without an error");
	TGTestExpectEqualInteger(&outcome, bridge.content.items.count, 2, "the real contacts load shows every contact");
	TGTestExpectTrue(&outcome, [[bridge captionText] isEqualToString:TGCloseFriendsFooterText(YES, NO, 1)],
			"the real footer counts the close friends once the load has finished");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestA404ForAContactFailsTheRealLoadWithItsCaption(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	client.contactWaiters = [NSMutableArray array];
	TGCloseFriendsScreenBridge *bridge = [[TGCloseFriendsScreenBridge alloc] init];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeAnswer(client, @"getContacts", 0, TGCloseFriendsBridgeUserList(@[ @1, @2, @3 ]));
	TGCloseFriendsBridgeWait(^BOOL{ return TGCloseFriendsBridgePending(client, @"getUser") == 3; });
	TGCloseFriendsBridgeAnswer(client, @"getUser", 2, TGCloseFriendsBridgeNotFound());
	TGCloseFriendsBridgeAnswer(client, @"getUser", 1, TDFixtureJSON(@"user", @{ @"id" : @1 }));
	TGCloseFriendsBridgeAnswer(client, @"getUser", 3, TDFixtureJSON(@"user", @{ @"id" : @3 }));
	TGCloseFriendsBridgeWait(^BOOL{ return results.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "a 404 for a contact completes the real load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isKindOfClass:NSError.class], "a 404 for a contact completes the real load with an error");
	TGTestExpectEqualInteger(&outcome, TGCloseFriendsBridgePending(client, @"getCloseFriends"), 0, "a failed contact list does not go on to the close list");
	TGTestExpectTrue(&outcome, [[bridge captionText] isEqualToString:TGCloseFriendsFooterText(YES, YES, 0)],
			"the real footer shows the failed text after a 404 for a contact");
	TGTestExpectTrue(&outcome, ![[bridge captionText] isEqualToString:TGCloseFriendsFooterText(NO, NO, 0)],
			"the real footer does not keep the loading text after a 404 for a contact");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestTheLastNotificationCarriesTheFinishedCaption(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	client.contactWaiters = [NSMutableArray array];
	TGCloseFriendsScreenBridge *bridge = [[TGCloseFriendsScreenBridge alloc] init];
	NSMutableArray *captions = [NSMutableArray array];
	[bridge loadWithCompletion:^(NSError *error) {
		[captions addObject:[bridge captionText] ?: @""];
	}];
	TGCloseFriendsBridgeAnswerRealContactsLoad(client);
	TGCloseFriendsBridgeWait(^BOOL{ return captions.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, captions.count, 1, "the real load notifies its caller exactly once");
	TGTestExpectTrue(&outcome, [captions.lastObject isEqualToString:TGCloseFriendsFooterText(YES, NO, 1)],
			"the caption seen at the last notification is the finished caption, not the loading one");

	return outcome;
}
