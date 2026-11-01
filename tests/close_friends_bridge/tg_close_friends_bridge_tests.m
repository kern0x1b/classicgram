#import "tg_close_friends_bridge_tests.h"

#import "TDError.h"
#import "TDFixtures.h"
#import "TDUser.h"
#import "../support/tg_client_test_double.h"
#import "TGCloseFriendsBridgeBase.h"
#import "TGCloseFriendsRow.h"
#import "TGCloseFriendsScreenBridge.h"
#import "TGCloseFriendsStatus.h"

@interface TGCloseFriendsBridgeHostSubject : TGCloseFriendsBridgeBase

@property (nonatomic, copy) NSArray *contacts;

@end

@implementation TGCloseFriendsBridgeHostSubject

- (void)callContacts:(void (^)(NSArray *, TDError *))completion {
	completion(self.contacts, nil);
}

@end

static BOOL TGCloseFriendsBridgeWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static TDUser *TGCloseFriendsBridgeUser(long long identifier) {
	return [TDUser objectWithJSON:TDFixtureJSON(@"user", @{ @"id" : @(identifier), @"first_name" : @"Host" }) error:nil];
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

static void TGCloseFriendsBridgeLoad(TGCloseFriendsBridgeHostSubject *bridge, NSMutableArray *results) {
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
	TGCloseFriendsBridgeHostSubject *bridge = [[TGCloseFriendsBridgeHostSubject alloc] init];
	bridge.contacts = @[ TGCloseFriendsBridgeUser(1), TGCloseFriendsBridgeUser(2), TGCloseFriendsBridgeUser(3) ];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeAnswer(client, @"getCloseFriends", 0, TGCloseFriendsBridgeUserList(@[ @1, @3 ]));
	TGCloseFriendsBridgeWait(^BOOL{ return TGCloseFriendsBridgePending(client, @"getUser") == 2; });
	TGCloseFriendsBridgeAnswer(client, @"getUser", 1, TDFixtureJSON(@"user", @{ @"id" : @1 }));
	TGCloseFriendsBridgeAnswer(client, @"getUser", 3, TDFixtureJSON(@"user", @{ @"id" : @3 }));
	TGCloseFriendsBridgeWait(^BOOL{ return results.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "the load completes exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isEqual:[NSNull null]], "a load whose answers are all ok completes without an error");
	TGTestExpectTrue(&outcome, bridge.loadFinished && !bridge.loadFailed, "a load whose answers are all ok ends finished and not failed");
	TGTestExpectEqualInteger(&outcome, bridge.content.items.count, 3, "the rows are the whole contact list");
	TGTestExpectTrue(&outcome, [bridge.content.items[0] selected] && ![bridge.content.items[1] selected] && [bridge.content.items[2] selected],
			"the rows for the close friends are checked and the others are not");
	TGTestExpectEqualInteger(&outcome, bridge.closeIds.count, 2, "the close list ids are kept for the commit");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestA404BeforeTheOthersFailsTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	TGCloseFriendsBridgeHostSubject *bridge = [[TGCloseFriendsBridgeHostSubject alloc] init];
	bridge.contacts = @[ TGCloseFriendsBridgeUser(1), TGCloseFriendsBridgeUser(2), TGCloseFriendsBridgeUser(3) ];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeAnswer(client, @"getCloseFriends", 0, TGCloseFriendsBridgeUserList(@[ @1, @3 ]));
	TGCloseFriendsBridgeWait(^BOOL{ return TGCloseFriendsBridgePending(client, @"getUser") == 2; });
	TGCloseFriendsBridgeAnswer(client, @"getUser", 3, TGCloseFriendsBridgeNotFound());
	TGCloseFriendsBridgeAnswer(client, @"getUser", 1, TDFixtureJSON(@"user", @{ @"id" : @1 }));
	TGCloseFriendsBridgeWait(^BOOL{ return results.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "a 404 on one close friend completes the load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isKindOfClass:NSError.class], "a 404 on one close friend completes the load with an error");
	TGTestExpectTrue(&outcome, bridge.loadFinished && bridge.loadFailed, "a 404 on one close friend ends the load finished and failed");
	TGTestExpectEqualInteger(&outcome, bridge.content.items.count, 0, "a failed load publishes no rows");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestA404AfterTheOthersFailsTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	TGCloseFriendsBridgeHostSubject *bridge = [[TGCloseFriendsBridgeHostSubject alloc] init];
	bridge.contacts = @[ TGCloseFriendsBridgeUser(1), TGCloseFriendsBridgeUser(2), TGCloseFriendsBridgeUser(3) ];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeAnswer(client, @"getCloseFriends", 0, TGCloseFriendsBridgeUserList(@[ @1, @3 ]));
	TGCloseFriendsBridgeWait(^BOOL{ return TGCloseFriendsBridgePending(client, @"getUser") == 2; });
	TGCloseFriendsBridgeAnswer(client, @"getUser", 1, TDFixtureJSON(@"user", @{ @"id" : @1 }));
	TGCloseFriendsBridgeAnswer(client, @"getUser", 3, TGCloseFriendsBridgeNotFound());
	TGCloseFriendsBridgeWait(^BOOL{ return results.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "a 404 that arrives last still completes the load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isKindOfClass:NSError.class], "a 404 that arrives last still completes the load with an error");
	TGTestExpectTrue(&outcome, bridge.loadFinished && bridge.loadFailed, "a 404 that arrives last still ends the load finished and failed");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestAnEmptyCloseListFinishesTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	TGCloseFriendsBridgeHostSubject *bridge = [[TGCloseFriendsBridgeHostSubject alloc] init];
	bridge.contacts = @[ TGCloseFriendsBridgeUser(1), TGCloseFriendsBridgeUser(2), TGCloseFriendsBridgeUser(3) ];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeAnswer(client, @"getCloseFriends", 0, TGCloseFriendsBridgeUserList(@[]));
	TGCloseFriendsBridgeWait(^BOOL{ return results.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "an empty close list completes the load exactly once");
	TGTestExpectEqualInteger(&outcome, TGCloseFriendsBridgePending(client, @"getUser"), 0, "an empty close list asks for no users");
	TGTestExpectTrue(&outcome, [results.firstObject isEqual:[NSNull null]], "an empty close list completes without an error");
	TGTestExpectTrue(&outcome, bridge.loadFinished && !bridge.loadFailed, "an empty close list ends finished and not failed");
	TGTestExpectEqualInteger(&outcome, bridge.content.items.count, 3, "an empty close list still shows every contact");

	return outcome;
}

TGTestOutcome TGCloseFriendsBridgeTestAFailedCloseListFailsTheLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	[TGClient setSharedInstanceForTesting:client];
	TGCloseFriendsBridgeHostSubject *bridge = [[TGCloseFriendsBridgeHostSubject alloc] init];
	bridge.contacts = @[ TGCloseFriendsBridgeUser(1), TGCloseFriendsBridgeUser(2) ];
	NSMutableArray *results = [NSMutableArray array];
	TGCloseFriendsBridgeLoad(bridge, results);
	TGCloseFriendsBridgeAnswer(client, @"getCloseFriends", 0, TDFixtureJSON(@"error", @{ @"code" : @500, @"message" : @"Internal" }));
	TGCloseFriendsBridgeWait(^BOOL{ return results.count > 0; });
	[TGClient setSharedInstanceForTesting:nil];

	TGTestExpectEqualInteger(&outcome, results.count, 1, "a failed close list completes the load exactly once");
	TGTestExpectTrue(&outcome, [results.firstObject isKindOfClass:NSError.class], "a failed close list completes the load with an error");
	TGTestExpectTrue(&outcome, bridge.loadFinished && bridge.loadFailed, "a failed close list ends the load finished and failed");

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
	TGTestExpectTrue(&outcome, bridge.loadFinished && !bridge.loadFailed, "the real contacts load ends finished and not failed");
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
