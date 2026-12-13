#import "tg_update_replay_tests.h"
#import "TDFixtures.h"
#import "tg_update_replay_harness.h"
#import "TDLib.h"
#import "TGClient+Private.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatStore.h"
#import "TGClient+UpdateHandling.h"
#import "TGDecodeFault.h"
#import "TGUpdateDecode.h"
#import "TGUpdateRoutes.h"

static NSArray<NSNumber *> *TGUpdateReplayChatIds(void) {
	return @[@7000000002, @7000000003, @(-300000001), @(-1001000000011), @(-1001000000012), @4294967313];
}

static NSArray<NSNumber *> *TGUpdateReplayUserIds(void) {
	return @[@7000000001, @7000000002, @7000000003];
}

static TGTestOutcome TGUpdateReplayFixturesAreTdJsonUpdates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	for (NSString *name in @[@"login", @"new_chat_private", @"update_user_ada", @"chat_gap", @"supergroup_replace", @"user_status_offline"]) {
		NSArray<NSString *> *lines = TGReplayFixture(name);
		TGTestExpectTrue(&outcome, lines.count > 0, "a replay fixture holds at least one update");
		for (NSString *line in lines) {
			NSData *data = [line dataUsingEncoding:NSUTF8StringEncoding];
			id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
			TGTestExpectTrue(&outcome, [object isKindOfClass:NSDictionary.class] && [object[@"@type"] isKindOfClass:NSString.class],
				"every replay fixture line is a td_json update object with an @type");
			TDError *decodeError = nil;
			TGTestExpectTrue(&outcome, [TDUpdate objectWithJSON:object error:&decodeError] != nil,
				"every replay fixture line decodes through the TDLib schema");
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

// An update in the Ignored group reaches no handler and is never decoded. The malformed field below would make a
// decode record a fault, so a clean fault log shows no decode happened. The handled control carries the same bad
// field and must fault, which proves the fault log does see a decode.
static TGTestOutcome TGUpdateReplayIgnoredUpdateIsNeverDecoded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	NSMutableArray<NSNumber *> *groups = [NSMutableArray array];
	TGUpdateSetDispatchProbe(^(TGUpdateGroup group) {
		[groups addObject:@(group)];
	});
	NSDictionary *ignored = @{@"@type" : @"updateChatUnreadPollVoteCount", @"chat_id" : @"not an int",
		@"unread_poll_vote_count" : @1};
	[TGDecodeFault clear];
	TGInboxItem *item = TGPrepareInboxItem(ignored);
	TGTestExpectTrue(&outcome, item.typed == nil && !item.prepared, "an ignored update is not decoded when it enters the inbox");
	[client handleUpdate:ignored preparedUpdate:item.typed prepared:item.prepared];
	TGTestExpectTrue(&outcome, groups.count == 1 && [groups.firstObject unsignedIntegerValue] == TGUpdateGroupIgnored,
		"an ignored update reaches the Ignored group and no handler");
	TGTestExpectTrue(&outcome, [TGDecodeFault recentFaults].count == 0,
		"an ignored update is never decoded, so its malformed field leaves no decode fault");
	[TGDecodeFault clear];
	NSDictionary *handled = @{@"@type" : @"updateChatTitle", @"chat_id" : @"not an int", @"title" : @"Control"};
	(void)TGPrepareInboxItem(handled);
	TGTestExpectTrue(&outcome, [TGDecodeFault recentFaults].count > 0,
		"control: a handled update with the same malformed field is decoded and faults");
	TGUpdateSetDispatchProbe(nil);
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

static TDChat *TGUpdateReplayChatTitled(NSString *title) {
	return [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @7000000002, @"title" : title})];
}

static NSDictionary *TGUpdateReplayChatPositionJSON(void) {
	return TDFixtureJSON(@"chatPosition", @{ @"list" : TDFixtureJSON(@"chatListMain", @{}), @"order" : @"100", @"is_pinned" : @NO});
}

static TGTestOutcome TGUpdateReplayChatRepositoryPatchesTitle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *stored = TGUpdateReplayChatTitled(@"Old title");
	TDUpdate *update = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateChatTitle", @{ @"chat_id" : @7000000002, @"title" : @"New title"})];
	TDChat *changed = [TDChatRepository applyUpdate:update toChat:stored];
	TGTestExpectTrue(&outcome, [changed.title isEqualToString:@"New title"], "updateChatTitle patches the title of the chat");
	TGTestExpectEqualLongLong(&outcome, changed.identifier, 7000000002, "a patched chat keeps its id");
	TGTestExpectTrue(&outcome, [stored.title isEqualToString:@"Old title"], "the repository returns a new chat and leaves the stored one unchanged");
	return outcome;
}

static TGTestOutcome TGUpdateReplayChatRepositoryKeepsPositionsAnUpdateLeavesEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *stored = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @7000000002, @"positions" : @[TGUpdateReplayChatPositionJSON()]})];
	TDUpdate *empty = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateChatLastMessage", @{ @"chat_id" : @7000000002, @"positions" : @[]})];
	TGTestExpectEqualInteger(&outcome, [TDChatRepository applyUpdate:empty toChat:stored].positions.count, 1,
		"updateChatLastMessage without positions keeps the chat's positions");
	TDUpdate *full = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateChatLastMessage", @{ @"chat_id" : @7000000002,
		@"positions" : @[TGUpdateReplayChatPositionJSON(), TGUpdateReplayChatPositionJSON()]})];
	TGTestExpectEqualInteger(&outcome, [TDChatRepository applyUpdate:full toChat:stored].positions.count, 2,
		"updateChatLastMessage with positions replaces the chat's positions");
	return outcome;
}

static TGTestOutcome TGUpdateReplayChatRepositoryReplacesWithTheCarriedChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDUpdateNewChat *update = (TDUpdateNewChat *)[TDUpdate objectWithJSON:TDFixtureJSON(@"updateNewChat", @{
		@"chat" : TDFixtureJSON(@"chat", @{ @"id" : @7000000002, @"title" : @"Carried"})})];
	TDChat *result = [TDChatRepository applyUpdate:update toChat:TGUpdateReplayChatTitled(@"Stored")];
	TGTestExpectTrue(&outcome, result == update.chat, "updateNewChat returns the carried chat object itself, so its rawJSON is kept");
	TGTestExpectTrue(&outcome, [result.title isEqualToString:@"Carried"], "updateNewChat replaces the stored chat's title");
	return outcome;
}

static TGTestOutcome TGUpdateReplayChatRepositoryDeclinesOtherUpdates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *stored = TGUpdateReplayChatTitled(@"Ada Lovelace");
	TDUpdate *userStatus = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateUserStatus", @{ @"user_id" : @7000000002,
		@"status" : TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @0})})];
	TGTestExpectTrue(&outcome, [TDChatRepository applyUpdate:userStatus toChat:stored] == nil, "a user status update is not a chat update");
	TGTestExpectTrue(&outcome, ![TDChatRepository patches:userStatus], "the chat repository does not patch a user status update");
	TDUpdate *position = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateChatPosition", @{ @"chat_id" : @7000000002,
		@"position" : TGUpdateReplayChatPositionJSON()})];
	TGTestExpectTrue(&outcome, [TDChatRepository applyUpdate:position toChat:stored] == nil,
		"updateChatPosition is hand-written in the chat store, so the chat repository declines it");
	TDUpdate *title = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateChatTitle", @{ @"chat_id" : @7000000002, @"title" : @"x"})];
	TGTestExpectTrue(&outcome, [TDChatRepository patches:title], "the chat repository patches updateChatTitle");
	return outcome;
}

static TGTestOutcome TGUpdateReplayChatRepositoryAppliesMentionRead(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDChat *stored = TGUpdateReplayChatTitled(@"Ada Lovelace");
	TDUpdate *read = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateMessageMentionRead", @{ @"chat_id" : @7000000002,
		@"message_id" : @1048576, @"unread_mention_count" : @3})];
	TGTestExpectEqualInteger(&outcome, [TDChatRepository applyUpdate:read toChat:stored].unreadMentionCount, 3,
		"updateMessageMentionRead sets the chat's unread mention count");
	return outcome;
}

static TGTestOutcome TGUpdateReplayEntityRepositoriesReplaceWithTheCarriedObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TDUpdateUser *user = (TDUpdateUser *)[TDUpdate objectWithJSON:TDFixtureJSON(@"updateUser", @{
		@"user" : TDFixtureJSON(@"user", @{ @"id" : @7000000002, @"first_name" : @"Ada"})})];
	TDUser *storedUser = [TDUser objectWithJSON:TDFixtureJSON(@"user", @{ @"id" : @7000000002, @"first_name" : @"Old"})];
	TGTestExpectTrue(&outcome, [TDUserRepository applyUpdate:user toUser:storedUser] == user.user,
		"updateUser replaces the stored user with the carried one");
	TDUpdateSupergroup *supergroup = (TDUpdateSupergroup *)[TDUpdate objectWithJSON:TDFixtureJSON(@"updateSupergroup", @{
		@"supergroup" : TDFixtureJSON(@"supergroup", @{ @"id" : @1000000011, @"member_count" : @1200})})];
	TDSupergroup *storedSupergroup = [TDSupergroup objectWithJSON:TDFixtureJSON(@"supergroup", @{ @"id" : @1000000011})];
	TGTestExpectEqualInteger(&outcome, [TDSupergroupRepository applyUpdate:supergroup toSupergroup:storedSupergroup].memberCount, 1200,
		"updateSupergroup replaces the stored supergroup with the carried one");
	TDUpdateBasicGroup *basicGroup = (TDUpdateBasicGroup *)[TDUpdate objectWithJSON:TDFixtureJSON(@"updateBasicGroup", @{
		@"basic_group" : TDFixtureJSON(@"basicGroup", @{ @"id" : @300000001, @"member_count" : @3})})];
	TDBasicGroup *storedBasicGroup = [TDBasicGroup objectWithJSON:TDFixtureJSON(@"basicGroup", @{ @"id" : @300000001})];
	TGTestExpectEqualInteger(&outcome, [TDBasicGroupRepository applyUpdate:basicGroup toBasicGroup:storedBasicGroup].memberCount, 3,
		"updateBasicGroup replaces the stored basic group with the carried one");
	return outcome;
}

static NSUInteger TGUpdateReplayPostsDuring(NSString *name, NSArray<NSString *> *lines, TGClient *client, TGTestOutcome *outcome) {
	__block NSUInteger posts = 0;
	id token = [[NSNotificationCenter defaultCenter] addObserverForName:name object:nil queue:nil
		usingBlock:^(NSNotification *note) {
			posts++;
		}];
	TGReplayApply(client, lines, TGReplayInsertThroughHandler, TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), outcome);
	[[NSNotificationCenter defaultCenter] removeObserver:token];
	return posts;
}

static TGTestOutcome TGUpdateReplayChatGapUpdatesAreStored(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"login"), TGReplayInsertThroughHandler,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	TGReplayApply(client, TGReplayFixture(@"chat_gap"), TGReplayInsertThroughHandler,
		@[@7000000002], @[@7000000002], &outcome);
	TDChat *ada = [client chatForId:7000000002];
	TGTestExpectEqualInteger(&outcome, ada.unreadMentionCount, 3, "updateMessageMentionRead sets Ada's unread mention count");
	TGTestExpectEqualInteger(&outcome, ada.unreadReactionCount, 2, "updateMessageUnreadReactions sets Ada's unread reaction count");
	TGTestExpectEqualLongLong(&outcome, ada.lastReadOutboxMessageId, 2097152, "updateChatReadOutbox sets Ada's last read outbox message");
	TGTestExpectTrue(&outcome, ada.hasScheduledMessages, "updateChatHasScheduledMessages sets Ada's scheduled-messages flag");
	TGTestExpectTrue(&outcome, [((TDChatThemeEmoji *)ada.theme).name isEqualToString:@"classic"], "updateChatTheme sets Ada's theme");
	TGTestExpectTrue(&outcome, ada.messageSenderId.kind == TDMessageSenderKindMessageSenderUser && ((TDMessageSenderUser *)ada.messageSenderId).userId == 7000000002,
		"updateChatMessageSender sets Ada's message sender");
	TGTestExpectEqualInteger(&outcome, ada.pendingJoinRequests.totalCount, 4, "updateChatPendingJoinRequests sets Ada's join request count");
	TGTestExpectEqualInteger(&outcome, ada.actionBar.kind, TDChatActionBarKindChatActionBarReportSpam, "updateChatActionBar sets Ada's action bar");
	TGTestExpectEqualInteger(&outcome, ada.blockList.kind, TDBlockListKindBlockListMain, "updateChatBlockList sets Ada's block list");
	TGTestExpectTrue(&outcome, ada.background != nil, "updateChatBackground sets Ada's background");
	return outcome;
}

static TGTestOutcome TGUpdateReplayChatGapPostsItsChangeNotifications(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray<NSString *> *lines = TGReplayFixture(@"chat_gap");
	TGClient *readOutbox = TGReplayNewClient();
	TGReplayApply(readOutbox, TGReplayFixture(@"login"), TGReplayInsertThroughHandler,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	TGTestExpectEqualInteger(&outcome, TGUpdateReplayPostsDuring(@"TGChatReadOutboxDidChangeNotification", lines, readOutbox, &outcome), 1,
		"updateChatReadOutbox posts its change notification once");
	TGClient *theme = TGReplayNewClient();
	TGReplayApply(theme, TGReplayFixture(@"login"), TGReplayInsertThroughHandler,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	TGTestExpectEqualInteger(&outcome, TGUpdateReplayPostsDuring(TGChatThemeDidChangeNotification, lines, theme, &outcome), 1,
		"updateChatTheme still posts its change notification once");
	return outcome;
}

static TGTestOutcome TGUpdateReplayUserReplaceKeepsTheCarriedRawJSON(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	NSString *line = TGReplayFixture(@"update_user_ada").firstObject;
	NSDictionary *carried = [NSJSONSerialization JSONObjectWithData:[line dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil][@"user"];
	TGReplayApply(client, TGReplayFixture(@"update_user_ada"), TGReplayInsertThroughHandler,
		@[], @[@7000000002], &outcome);
	TGTestExpectTrue(&outcome, [[client userRecordsById][@7000000002].rawJSON isEqualToDictionary:carried],
		"updateUser stores the carried user object, so its rawJSON is the update's user");
	return outcome;
}

static TGTestOutcome TGUpdateReplaySupergroupReplaceKeepsTheCarriedRawJSON(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"login"), TGReplayInsertThroughHandler,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	NSString *line = TGReplayFixture(@"supergroup_replace").firstObject;
	NSDictionary *carried = [NSJSONSerialization JSONObjectWithData:[line dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil][@"supergroup"];
	TGReplayApply(client, TGReplayFixture(@"supergroup_replace"), TGReplayInsertThroughHandler,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	TDSupergroup *stored = client.supergroupsById[@1000000011];
	TGTestExpectEqualInteger(&outcome, stored.memberCount, 1500, "updateSupergroup replaces the stored supergroup's member count");
	TGTestExpectTrue(&outcome, [stored.rawJSON isEqualToDictionary:carried], "updateSupergroup stores the carried supergroup object, so its rawJSON is the update's");
	return outcome;
}

static TGTestOutcome TGUpdateReplayMalformedChatUpdatesAreReported(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray<NSString *> *lines = TGReplayFixture(@"malformed_chat_updates");
	NSArray<NSString *> *names = @[
		@"TGChatActionBarDidChangeNotification",
		@"TGChatMemberDidChangeNotification",
		@"TGChatOnlineMemberCountDidChangeNotification",
		@"TGChatPendingJoinRequestsDidChangeNotification",
		@"TGChatSlowModeDelayDidChangeNotification",
	];
	__block NSUInteger posts = 0;
	[TGDecodeFault clear];
	TGClient *client = TGReplayNewClient();
	TGReplayApply(client, TGReplayFixture(@"login"), TGReplayInsertThroughHandler,
		TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	TGTestExpectEqualInteger(&outcome, [[TGDecodeFault recentFaults] count], 0, "the login fixture decodes without a decode fault");
	NSMutableArray *tokens = [NSMutableArray array];
	for (NSString *name in names)
		[tokens addObject:[[NSNotificationCenter defaultCenter] addObserverForName:name object:nil queue:nil
			usingBlock:^(NSNotification *note) {
				posts++;
			}]];
	TGReplayApply(client, lines, TGReplayInsertThroughHandler, TGUpdateReplayChatIds(), TGUpdateReplayUserIds(), &outcome);
	for (id token in tokens)
		[[NSNotificationCenter defaultCenter] removeObserver:token];
	TGTestExpectEqualInteger(&outcome, posts, 0, "a malformed chat update posts nothing");
	NSDictionary<NSString *, NSString *> *updateTypes = @{
		@"TGChatActionBarDidChangeNotification" : @"TDUpdateChatActionBar",
		@"TGChatMemberDidChangeNotification" : @"TDUpdateChatMember",
		@"TGChatOnlineMemberCountDidChangeNotification" : @"TDUpdateChatOnlineMemberCount",
		@"TGChatPendingJoinRequestsDidChangeNotification" : @"TDUpdateChatPendingJoinRequests",
		@"TGChatSlowModeDelayDidChangeNotification" : @"TDUpdateSupergroupFullInfo",
	};
	NSMutableArray<NSString *> *reasons = [NSMutableArray array];
	for (TGDecodeFaultRecord *record in [TGDecodeFault recentFaults])
		if (record.source == TGDecodeSourceUpdate)
			[reasons addObject:record.reason];
	TGTestExpectEqualInteger(&outcome, [reasons count], names.count, "each malformed chat update is reported once as a decode fault");
	for (NSString *name in names) {
		NSString *prefix = [updateTypes[name] stringByAppendingString:@"."];
		BOOL reported = NO;
		for (NSString *reason in reasons)
			reported = reported || [reason hasPrefix:prefix];
		TGTestExpectTrue(&outcome, reported, "a malformed update is reported under its own update type");
	}
	return outcome;
}

static TGTestOutcome TGUpdateReplayMalformedUpdatesAreNotDispatched(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray<NSDictionary *> *malformed = @[
		TDFixtureJSON(@"updateChatOnlineMemberCount", @{ @"chat_id" : @"1", @"online_member_count" : @2}),
		TDFixtureJSON(@"updateChatPendingJoinRequests", @{ @"chat_id" : @"1"}),
		TDFixtureJSON(@"updateChatMember", @{ @"chat_id" : @"1"}),
		TDFixtureJSON(@"updateChatActionBar", @{ @"chat_id" : @"1"}),
		TDFixtureJSON(@"updateSupergroupFullInfo", @{ @"supergroup_id" : @"1"}),
	];
	for (NSDictionary *update in malformed) {
		[TGDecodeFault clear];
		__block NSUInteger posts = 0;
		id token = [[NSNotificationCenter defaultCenter] addObserverForName:nil object:nil queue:nil
			usingBlock:^(NSNotification *note) {
				posts++;
			}];
		TGClient *client = TGReplayNewClient();
		[client handleUpdate:update];
		[[NSNotificationCenter defaultCenter] removeObserver:token];
		NSArray<TGDecodeFaultRecord *> *faults = [TGDecodeFault recentFaults];
		TGTestExpectEqualInteger(&outcome, faults.count, 1, "a malformed update is recorded as one decode fault");
		TGTestExpectTrue(&outcome, faults.count == 1 && faults.firstObject.source == TGDecodeSourceUpdate &&
			[faults.firstObject.typeName isEqualToString:@"TDUpdate"],
			"the fault names the update source and the update type");
		TGTestExpectEqualInteger(&outcome, posts, 0, "a malformed update is not dispatched, so nothing is posted");
	}
	[TGDecodeFault clear];
	__block NSUInteger validPosts = 0;
	id validToken = [[NSNotificationCenter defaultCenter] addObserverForName:nil object:nil queue:nil
		usingBlock:^(NSNotification *note) {
			validPosts++;
		}];
	[TGReplayNewClient() handleUpdate:TDFixtureJSON(@"updateChatOnlineMemberCount", @{ @"chat_id" : @1, @"online_member_count" : @2})];
	[[NSNotificationCenter defaultCenter] removeObserver:validToken];
	TGTestExpectEqualInteger(&outcome, [[TGDecodeFault recentFaults] count], 0, "a valid update is not a decode fault");
	TGTestExpectTrue(&outcome, validPosts > 0, "a valid update is still dispatched");
	return outcome;
}

const TGTestCaseEntry TGUpdateReplayCases[] = {
	{"update_replay_fixtures_are_td_json_updates", TGUpdateReplayFixturesAreTdJsonUpdates},
	{"update_replay_login_with_typed_chat_insert", TGUpdateReplayLoginWithTypedChatInsert},
	{"update_replay_new_chat_private_is_stored", TGUpdateReplayRegressionNewChatPrivate},
	{"update_replay_login_through_handler_stores_chats", TGUpdateReplayRegressionLoginThroughHandler},
	{"update_replay_user_name_lookup_finds_updated_user", TGUpdateReplayRegressionUserNameLookup},
	{"update_replay_user_status_moves_stored_record", TGUpdateReplayRegressionUserStatusRecord},
	{"update_replay_ignored_update_is_never_decoded", TGUpdateReplayIgnoredUpdateIsNeverDecoded},
	{"update_replay_new_message_posts_its_presentation", TGUpdateReplayNewMessagePostsItsPresentation},
	{"update_replay_message_sent_posts_the_new_id_for_the_old", TGUpdateReplayMessageSentPostsTheNewIdForTheOld},
	{"update_replay_permanent_delete_posts_the_id_without_a_presentation", TGUpdateReplayPermanentDeletePostsTheIdWithoutAPresentation},
	{"update_replay_chat_repository_patches_title", TGUpdateReplayChatRepositoryPatchesTitle},
	{"update_replay_chat_repository_keeps_positions_an_update_leaves_empty", TGUpdateReplayChatRepositoryKeepsPositionsAnUpdateLeavesEmpty},
	{"update_replay_chat_repository_replaces_with_the_carried_chat", TGUpdateReplayChatRepositoryReplacesWithTheCarriedChat},
	{"update_replay_chat_repository_declines_other_updates", TGUpdateReplayChatRepositoryDeclinesOtherUpdates},
	{"update_replay_chat_repository_applies_mention_read", TGUpdateReplayChatRepositoryAppliesMentionRead},
	{"update_replay_entity_repositories_replace_with_the_carried_object", TGUpdateReplayEntityRepositoriesReplaceWithTheCarriedObject},
	{"update_replay_chat_gap_updates_are_stored", TGUpdateReplayChatGapUpdatesAreStored},
	{"update_replay_chat_gap_posts_its_change_notifications", TGUpdateReplayChatGapPostsItsChangeNotifications},
	{"update_replay_user_replace_keeps_the_carried_raw_json", TGUpdateReplayUserReplaceKeepsTheCarriedRawJSON},
	{"update_replay_supergroup_replace_keeps_the_carried_raw_json", TGUpdateReplaySupergroupReplaceKeepsTheCarriedRawJSON},
	{"update_replay_malformed_chat_updates_are_reported", TGUpdateReplayMalformedChatUpdatesAreReported},
	{"update_replay_malformed_updates_are_not_dispatched", TGUpdateReplayMalformedUpdatesAreNotDispatched},
};

const size_t TGUpdateReplayCaseCount = sizeof(TGUpdateReplayCases) / sizeof(TGUpdateReplayCases[0]);

