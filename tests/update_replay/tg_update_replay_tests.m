#import "tg_update_replay_tests.h"
#import "tg_update_replay_harness.h"
#import "TDLib.h"
#import "TGClient+Private.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatStore.h"

static NSArray<NSNumber *> *TGUpdateReplayChatIds(void) {
	return @[@7000000002, @7000000003, @(-300000001), @(-1001000000011), @(-1001000000012), @4294967313];
}

static NSArray<NSNumber *> *TGUpdateReplayUserIds(void) {
	return @[@7000000001, @7000000002, @7000000003];
}

static TGTestOutcome TGUpdateReplayFixturesAreTdJsonUpdates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	for (NSString *name in @[@"login", @"new_chat_private", @"update_user_ada"]) {
		NSArray<NSString *> *lines = TGReplayFixture(name);
		TGTestExpectTrue(&outcome, lines.count > 0, "a replay fixture holds at least one update");
		for (NSString *line in lines) {
			NSData *data = [line dataUsingEncoding:NSUTF8StringEncoding];
			id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
			TGTestExpectTrue(&outcome, [object isKindOfClass:NSDictionary.class] && [object[@"@type"] isKindOfClass:NSString.class],
				"every replay fixture line is a td_json update object with an @type");
		}
	}
	return outcome;
}

static TGTestOutcome TGUpdateReplayKnownCrashNewChatPrivate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"new_chat_private"), TGReplayInsertThroughHandler,
		@[@7000000002], @[@7000000002], &outcome);
	TDChat *ada = [client chatForId:7000000002];
	TGTestExpectTrue(&outcome, ada != nil, "updateNewChat stores the private chat");
	TGTestExpectTrue(&outcome, [ada.title isEqualToString:@"Ada Lovelace"], "the stored private chat keeps its title");
	return outcome;
}

static TGTestOutcome TGUpdateReplayKnownCrashUserNameLookup(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"update_user_ada"), TGReplayInsertThroughHandler,
		@[], @[@7000000002], &outcome);
	TGTestExpectTrue(&outcome, [[client nameForUserId:7000000002] isEqualToString:@"Ada Lovelace"],
		"nameForUserId: finds the name that updateUser stored for Ada");
	TGTestExpectTrue(&outcome, [[client usernameForUserId:7000000002] isEqualToString:@"ada"],
		"usernameForUserId: finds the username that updateUser stored for Ada");
	return outcome;
}

static TGTestOutcome TGUpdateReplayKnownCrashUserStatusRecord(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"user_status_offline"), TGReplayInsertThroughHandler,
		@[], @[@7000000002], &outcome);
	TGTestExpectEqualInteger(&outcome, [client userRecordsById][@7000000002].status.kind, TDUserStatusKindUserStatusOffline,
		"updateUserStatus moves Ada's stored user record to offline");
	return outcome;
}

static void TGUpdateReplayExpectLoginState(TGClient *client, TGTestOutcome *outcome) {
	TDChat *ada = [client chatForId:7000000002];
	TGTestExpectTrue(outcome, ada != nil, "after login Ada's private chat is in the store");
	TGTestExpectTrue(outcome, [ada.title isEqualToString:@"Ada Lovelace"], "after login Ada's chat keeps its title");
	TGTestExpectEqualInteger(outcome, ada.unreadCount, 1, "updateChatReadInbox leaves Ada's chat with one unread");
	TDChat *basic = [client chatForId:-300000001];
	TGTestExpectTrue(outcome, [basic.title isEqualToString:@"Replay basic renamed"], "updateChatTitle renames the basic group");
	TDChat *supergroup = [client chatForId:-1001000000011];
	TGTestExpectEqualInteger(outcome, supergroup.notificationSettings.muteFor, 3600,
		"updateChatNotificationSettings mutes the supergroup for an hour");
	TGTestExpectEqualInteger(outcome, [client supergroupForChat:supergroup].memberCount, 1200,
		"updateSupergroup gives the supergroup its member count");
	TGTestExpectTrue(outcome, [client userRecordsById][@7000000002].firstName.length > 0,
		"updateUser stores Ada's user record with a first name");
}

static TGTestOutcome TGUpdateReplayKnownCrashLoginThroughHandler(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"login"), TGReplayInsertThroughHandler,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	TGUpdateReplayExpectLoginState(client, &outcome);
	return outcome;
}

static TGTestOutcome TGUpdateReplayLoginWithTypedChatInsert(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"login"), TGReplayInsertChatsTyped,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	TGUpdateReplayExpectLoginState(client, &outcome);
	return outcome;
}

const TGTestCaseEntry TGUpdateReplayCases[] = {
	{"update_replay_fixtures_are_td_json_updates", TGUpdateReplayFixturesAreTdJsonUpdates},
	{"update_replay_login_with_typed_chat_insert", TGUpdateReplayLoginWithTypedChatInsert},
};

const size_t TGUpdateReplayCaseCount = sizeof(TGUpdateReplayCases) / sizeof(TGUpdateReplayCases[0]);

const TGTestCaseEntry TGUpdateReplayKnownCrashCases[] = {
	{"known_crash_update_new_chat_private", TGUpdateReplayKnownCrashNewChatPrivate},
	{"known_crash_login_through_handler", TGUpdateReplayKnownCrashLoginThroughHandler},
	{"known_crash_update_user_name_lookup", TGUpdateReplayKnownCrashUserNameLookup},
	{"known_crash_update_user_status_record", TGUpdateReplayKnownCrashUserStatusRecord},
};

const size_t TGUpdateReplayKnownCrashCaseCount = sizeof(TGUpdateReplayKnownCrashCases) / sizeof(TGUpdateReplayKnownCrashCases[0]);
