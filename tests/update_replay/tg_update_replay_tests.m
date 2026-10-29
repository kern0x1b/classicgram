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

static TGTestOutcome TGUpdateReplayRegressionNewChatPrivate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"new_chat_private"), TGReplayInsertThroughHandler,
		@[@7000000002], @[@7000000002], &outcome);
	TDChat *ada = [client chatForId:7000000002];
	TGTestExpectTrue(&outcome, ada != nil, "updateNewChat stores the private chat");
	TGTestExpectTrue(&outcome, [ada.title isEqualToString:@"Ada Lovelace"], "the stored private chat keeps its title");
	return outcome;
}

static TGTestOutcome TGUpdateReplayRegressionUserNameLookup(void) {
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

static TGTestOutcome TGUpdateReplayRegressionUserStatusRecord(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"update_user_ada"), TGReplayInsertThroughHandler,
		@[], @[@7000000002], &outcome);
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

static TGTestOutcome TGUpdateReplayRegressionLoginThroughHandler(void) {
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

static NSArray *TGUpdateReplayMessageChangesDuring(NSArray<NSString *> *lines, TGClient *client, TGTestOutcome *outcome) {
	NSMutableArray *changes = [NSMutableArray array];
	id token = [[NSNotificationCenter defaultCenter] addObserverForName:TGMessageDidChangeNotification
																 object:nil
																  queue:nil
															 usingBlock:^(NSNotification *note) {
																 [changes addObject:note.userInfo];
															 }];
	TGReplayApply(client, lines, TGReplayInsertThroughHandler, TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), outcome);
	[[NSNotificationCenter defaultCenter] removeObserver:token];
	return changes;
}

static TGTestOutcome TGUpdateReplayNewMessagePostsItsPresentation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	NSArray *changes = TGUpdateReplayMessageChangesDuring(TGReplayFixture(@"login"), client, &outcome);
	NSUInteger matches = 0;
	for (NSDictionary *info in changes) {
		TGMessagePresentation *presentation = info[TGMessageDataKey];
		if ([presentation isKindOfClass:TGMessagePresentation.class] && presentation.message.identifier == 2097152)
			matches++;
	}
	TGTestExpectEqualInteger(&outcome, matches, 1,
		"updateNewMessage posts one TGMessagePresentation carrying the typed message");
	return outcome;
}

static TGTestOutcome TGUpdateReplayMessageSentPostsTheNewIdForTheOld(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	NSArray *changes = TGUpdateReplayMessageChangesDuring(TGReplayFixture(@"login"), client, &outcome);
	NSUInteger matches = 0;
	for (NSDictionary *info in changes) {
		TGMessagePresentation *presentation = info[TGMessageDataKey];
		if ([presentation isKindOfClass:TGMessagePresentation.class] && presentation.message.identifier == 3145728 && [info[TGMessageDeletedIdKey] longLongValue] == 3145727)
			matches++;
	}
	TGTestExpectEqualInteger(&outcome, matches, 1,
		"updateMessageSendSucceeded posts the sent message with the old id as its deleted id");
	return outcome;
}

static TGTestOutcome TGUpdateReplayPermanentDeletePostsTheIdWithoutAPresentation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	NSArray *changes = TGUpdateReplayMessageChangesDuring(TGReplayFixture(@"login"), client, &outcome);
	NSUInteger matches = 0;
	for (NSDictionary *info in changes) {
		if ([info[TGMessageDeletedIdKey] longLongValue] == 1048576 && !info[TGMessageDataKey])
			matches++;
	}
	TGTestExpectEqualInteger(&outcome, matches, 1,
		"a permanent delete posts the deleted id and no presentation");
	return outcome;
}

const TGTestCaseEntry TGUpdateReplayCases[] = {
	{"update_replay_fixtures_are_td_json_updates", TGUpdateReplayFixturesAreTdJsonUpdates},
	{"update_replay_login_with_typed_chat_insert", TGUpdateReplayLoginWithTypedChatInsert},
	{"update_replay_new_chat_private_is_stored", TGUpdateReplayRegressionNewChatPrivate},
	{"update_replay_login_through_handler_stores_chats", TGUpdateReplayRegressionLoginThroughHandler},
	{"update_replay_user_name_lookup_finds_updated_user", TGUpdateReplayRegressionUserNameLookup},
	{"update_replay_user_status_moves_stored_record", TGUpdateReplayRegressionUserStatusRecord},
	{"update_replay_new_message_posts_its_presentation", TGUpdateReplayNewMessagePostsItsPresentation},
	{"update_replay_message_sent_posts_the_new_id_for_the_old", TGUpdateReplayMessageSentPostsTheNewIdForTheOld},
	{"update_replay_permanent_delete_posts_the_id_without_a_presentation", TGUpdateReplayPermanentDeletePostsTheIdWithoutAPresentation},
};

const size_t TGUpdateReplayCaseCount = sizeof(TGUpdateReplayCases) / sizeof(TGUpdateReplayCases[0]);

