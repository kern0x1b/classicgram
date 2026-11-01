#import "tg_demo_tests.h"
#import "MANIFEST.h"
#import "TDError.h"
#import <Foundation/Foundation.h>
#import <string.h>

NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

void *td_json_client_create(void);
void td_json_client_send(void *client, const char *request);
const char *td_json_client_receive(void *client, double timeout);
void td_json_client_destroy(void *client);

static NSString *TGDemoFill(NSString *template) {
	NSDictionary *ids = @{
		@"anna_id": @(TGDemoManifestAnnaId),
		@"ben_id": @(TGDemoManifestBenId),
		@"design_crit_id": @(TGDemoManifestDesignCritId),
		@"design_crit_supergroup_id": @(TGDemoManifestDesignCritSupergroupId),
		@"weekend_hikers_id": @(TGDemoManifestWeekendHikersId),
		@"weekend_hikers_group_id": @(TGDemoManifestWeekendHikersGroupId),
		@"notes_topic_id": @(TGDemoManifestNotesTopicId),
		@"anna_first_message_id": @(TGDemoManifestAnnaFirstMessageId),
		@"sticker_file_id": @(TGDemoManifestStickerFileId),
		@"sticker_download_file_id": @(TGDemoManifestStickerDownloadFileId),
		@"second_session_id": @(TGDemoManifestSecondSessionId),
		@"work_folder_id": @(TGDemoManifestWorkFolderId),
		@"missing_id": @(TGDemoManifestMissingId),
	};
	NSString *text = template;
	for (NSString *key in ids)
		text = [text stringByReplacingOccurrencesOfString:[NSString stringWithFormat:@"{%@}", key] withString:[ids[key] stringValue]];
	return text;
}

static void TGDemoSend(void *client, NSString *request) {
	td_json_client_send(client, TGDemoFill(request).UTF8String);
}

static NSDictionary *TGDemoParse(NSString *text) {
	return [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
}

static NSArray *TGDemoDrain(void *client) {
	NSMutableArray *objects = [NSMutableArray array];
	const char *text = NULL;
	while ((text = td_json_client_receive(client, 0)) != NULL)
		[objects addObject:TGDemoParse([NSString stringWithUTF8String:text])];
	return objects;
}

static BOOL TGDemoDecodes(NSDictionary *object) {
	NSString *type = object[@"@type"];
	if (![type isKindOfClass:NSString.class])
		return NO;
	NSString *name = [NSString stringWithFormat:@"TD%@%@", [[type substringToIndex:1] uppercaseString], [type substringFromIndex:1]];
	Class cls = NSClassFromString(name);
	if (!cls)
		return NO;
	TDError *error = nil;
	return [(id)cls objectWithJSON:object error:&error] != nil;
}

static BOOL TGDemoAllDecode(NSArray *objects) {
	for (NSDictionary *object in objects) {
		if (!TGDemoDecodes(object))
			return NO;
	}
	return YES;
}

static NSDictionary *TGDemoAnswerTo(NSArray *objects, NSString *extra) {
	for (NSDictionary *object in objects) {
		if ([object[@"@extra"] isEqualToString:extra])
			return object;
	}
	return nil;
}

static NSInteger TGDemoCountOf(NSArray *objects, NSString *type) {
	NSInteger count = 0;
	for (NSDictionary *object in objects) {
		if ([object[@"@type"] isEqualToString:type])
			count++;
	}
	return count;
}

static NSInteger TGDemoIndexOf(NSArray *objects, NSString *type) {
	for (NSUInteger index = 0; index < objects.count; index++) {
		if ([objects[index][@"@type"] isEqualToString:type])
			return (NSInteger)index;
	}
	return -1;
}

static NSInteger TGDemoIndexOfAnswer(NSArray *objects, NSString *extra) {
	for (NSUInteger index = 0; index < objects.count; index++) {
		if ([objects[index][@"@extra"] isEqualToString:extra])
			return (NSInteger)index;
	}
	return -1;
}

static const TGDemoManifestChat *TGDemoChatFact(long long chatID) {
	for (long long index = 0; index < TGDemoManifestChatCount; index++) {
		if (TGDemoManifestChats[index].chat_id == chatID)
			return &TGDemoManifestChats[index];
	}
	return NULL;
}

static const TGDemoManifestSavedTopic *TGDemoSavedTopicFact(long long topicID) {
	for (long long index = 0; index < TGDemoManifestSavedTopicCount; index++) {
		if (TGDemoManifestSavedTopics[index].topic_id == topicID)
			return &TGDemoManifestSavedTopics[index];
	}
	return NULL;
}

static TGTestOutcome TGDemoScenarioObjectsDecodeStrictly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSInteger total = 0;
	NSInteger failures = 0;
	for (NSString *name in @[@"users", @"chats", @"messages", @"options", @"settings", @"profile", @"account", @"stickers", @"folders", @"reactions", @"typing", @"saved_topics", @"groups", @"group_1000001700001", @"group_1000001700002", @"group_1000001700003", @"group_2000001", @"group_2000002", @"group_2000003", @"group_2000004"]) {
		for (NSString *line in TGDemoScenarioLines(name)) {
			total++;
			if (!TGDemoDecodes(TGDemoParse(line)))
				failures++;
		}
	}
	TGTestExpectEqualInteger(&outcome, failures, 0, "every scenario object decodes through its generated class");
	TGTestExpectEqualInteger(&outcome, total, (NSInteger)TGDemoManifestScenarioTotalLines, "every scenario line is one object that decodes");
	return outcome;
}

static TGTestOutcome TGDemoStartupReachesReadyState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	NSArray *first = TGDemoDrain(client);
	TGDemoSend(client, @"{\"@type\":\"setTdlibParameters\",\"@extra\":\"p1\"}");
	NSArray *after = TGDemoDrain(client);
	TGTestExpectEqualInteger(&outcome, (NSInteger)first.count, 1, "a new client starts with one update");
	TGTestExpectTrue(&outcome, TGDemoAllDecode(after), "every startup update and answer decodes strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(after, @"updateOption"), (NSInteger)TGDemoManifestScenarioOptionsLines, "the options from the scenario are announced");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(after, @"p1")[@"@type"] isEqualToString:@"ok"], "setTdlibParameters answers ok");
	NSDictionary *ready = nil;
	for (NSDictionary *object in after) {
		if ([object[@"@type"] isEqualToString:@"updateAuthorizationState"])
			ready = object[@"authorization_state"];
	}
	TGTestExpectTrue(&outcome, [ready[@"@type"] isEqualToString:@"authorizationStateReady"], "the last authorization update is ready");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoChatListsAnnounceThenEnd(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	TGDemoSend(client, @"{\"@type\":\"loadChats\",\"chat_list\":{\"@type\":\"chatListMain\"},\"limit\":50,\"@extra\":\"l1\"}");
	NSArray *loaded = TGDemoDrain(client);
	TGDemoSend(client, @"{\"@type\":\"loadChats\",\"chat_list\":{\"@type\":\"chatListMain\"},\"limit\":50,\"@extra\":\"l2\"}");
	NSArray *ended = TGDemoDrain(client);
	TGDemoSend(client, @"{\"@type\":\"getChats\",\"chat_list\":{\"@type\":\"chatListMain\"},\"limit\":50,\"@extra\":\"g1\"}");
	NSArray *listed = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(loaded), "the main list's announcements decode strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(loaded, @"updateNewChat"), (NSInteger)TGDemoManifestMainChatCount, "the main list announces every chat outside the archive");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(loaded, @"l1")[@"@type"] isEqualToString:@"ok"], "the first loadChats answers ok");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(ended, @"l2")[@"code"] integerValue], 404, "the second loadChats answers 404 at the end of the list");
	NSArray *chatIDs = TGDemoAnswerTo(listed, @"g1")[@"chat_ids"];
	TGTestExpectEqualInteger(&outcome, (NSInteger)chatIDs.count, (NSInteger)TGDemoManifestMainChatCount, "getChats lists every chat the main list announced");
	TGTestExpectEqualInteger(&outcome, [chatIDs.firstObject longLongValue], -1000001700001, "the newest pinned chat comes first");
	TGDemoSend(client, @"{\"@type\":\"loadChats\",\"chat_list\":{\"@type\":\"chatListArchive\"},\"limit\":50,\"@extra\":\"a1\"}");
	NSArray *archived = TGDemoDrain(client);
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(archived, @"updateNewChat"), 1, "the archive announces one chat");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoHistoryPagesNewestFirst(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSString *newestRequest = @"{\"@type\":\"getChatHistory\",\"chat_id\":{anna_id},\"from_message_id\":0,\"offset\":0,\"limit\":5,\"only_local\":false,\"@extra\":\"h1\"}";
	TGDemoSend(client, newestRequest);
	NSArray *newest = TGDemoAnswerTo(TGDemoDrain(client), @"h1")[@"messages"];
	TGTestExpectEqualInteger(&outcome, (NSInteger)newest.count, [TGDemoParse(TGDemoFill(newestRequest))[@"limit"] integerValue], "a page holds the requested limit");
	TGTestExpectEqualInteger(&outcome, [newest.firstObject[@"id"] longLongValue], TGDemoChatFact(1000002)->last_message_id, "a page from the last message starts with the newest");
	NSString *olderRequest = [NSString stringWithFormat:@"{\"@type\":\"getChatHistory\",\"chat_id\":{anna_id},\"from_message_id\":%lld,\"offset\":0,\"limit\":3,\"only_local\":false,\"@extra\":\"h2\"}", TGDemoChatFact(1000002)->read_message_id];
	TGDemoSend(client, olderRequest);
	NSDictionary *older = TGDemoAnswerTo(TGDemoDrain(client), @"h2");
	NSArray *olderMessages = older[@"messages"];
	TGTestExpectEqualInteger(&outcome, [older[@"total_count"] integerValue], TGDemoChatFact(1000002)->messages, "the total counts every message in the chat");
	TGTestExpectEqualInteger(&outcome, [olderMessages.firstObject[@"id"] longLongValue], TGDemoChatFact(1000002)->read_message_id, "a page from a message includes that message first");
	TGDemoSend(client, @"{\"@type\":\"getChatHistory\",\"chat_id\":{missing_id},\"from_message_id\":0,\"offset\":0,\"limit\":5,\"only_local\":false,\"@extra\":\"h3\"}");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(TGDemoDrain(client), @"h3")[@"code"] integerValue], 404, "history of an unknown chat answers 404");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoSendAnnouncesThenAnswersThenConfirms(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	TGDemoSend(client, @"{\"@type\":\"sendMessage\",\"chat_id\":{anna_id},\"input_message_content\":{\"@type\":\"inputMessageText\",\"text\":{\"@type\":\"formattedText\",\"text\":\"Test send\",\"entities\":[]},\"clear_draft\":false},\"@extra\":\"m1\"}");
	NSArray *sent = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(sent), "the send's updates and answer decode strictly");
	NSInteger announced = TGDemoIndexOf(sent, @"updateNewMessage");
	NSInteger answered = TGDemoIndexOfAnswer(sent, @"m1");
	NSInteger confirmed = TGDemoIndexOf(sent, @"updateMessageSendSucceeded");
	NSInteger previewed = TGDemoIndexOf(sent, @"updateChatLastMessage");
	TGTestExpectTrue(&outcome, announced >= 0 && announced < answered, "the pending message is announced before the answer");
	TGTestExpectTrue(&outcome, answered < confirmed && confirmed < previewed, "the confirmation and the new last message follow the answer");
	NSDictionary *answer = TGDemoAnswerTo(sent, @"m1");
	TGTestExpectTrue(&outcome, [answer[@"sending_state"][@"@type"] isEqualToString:@"messageSendingStatePending"], "the answer is still pending");
	TGDemoSend(client, @"{\"@type\":\"getChatHistory\",\"chat_id\":{anna_id},\"from_message_id\":0,\"offset\":0,\"limit\":1,\"only_local\":false,\"@extra\":\"h1\"}");
	NSDictionary *latest = [TGDemoAnswerTo(TGDemoDrain(client), @"h1")[@"messages"] firstObject];
	TGTestExpectTrue(&outcome, [latest[@"content"][@"text"][@"text"] isEqualToString:@"Test send"], "the sent text is the newest message in the chat");
	TGTestExpectTrue(&outcome, [latest[@"is_outgoing"] boolValue], "the sent message is outgoing");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoViewMessagesClearsUnread(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSString *viewRequest = [NSString stringWithFormat:@"{\"@type\":\"viewMessages\",\"chat_id\":{anna_id},\"message_ids\":[%lld],\"force_read\":true,\"@extra\":\"v1\"}", TGDemoChatFact(1000002)->last_message_id];
	TGDemoSend(client, viewRequest);
	NSArray *viewed = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(viewed), "the read update and the answer decode strictly");
	NSDictionary *read = viewed.count > 0 ? viewed[0] : nil;
	TGTestExpectTrue(&outcome, [read[@"@type"] isEqualToString:@"updateChatReadInbox"], "viewing announces the read inbox");
	TGTestExpectEqualInteger(&outcome, [read[@"unread_count"] integerValue], 0, "the unread count drops to zero");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(viewed, @"v1")[@"@type"] isEqualToString:@"ok"], "viewMessages answers ok");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoChatListActionsAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	TGDemoSend(client, @"{\"@type\":\"toggleChatIsMarkedAsUnread\",\"chat_id\":{anna_id},\"is_marked_as_unread\":true,\"@extra\":\"m1\"}");
	NSArray *marked = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(marked), "the unread mark and its answer decode strictly");
	TGTestExpectTrue(&outcome, [marked.firstObject[@"@type"] isEqualToString:@"updateChatIsMarkedAsUnread"], "marking announces the unread mark");
	TGTestExpectTrue(&outcome, [marked.firstObject[@"is_marked_as_unread"] boolValue], "the announced mark is set");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(marked, @"m1")[@"@type"] isEqualToString:@"ok"], "toggleChatIsMarkedAsUnread answers ok");
	TGDemoSend(client, @"{\"@type\":\"toggleChatIsPinned\",\"chat_list\":{\"@type\":\"chatListMain\"},\"chat_id\":{ben_id},\"is_pinned\":true,\"@extra\":\"p1\"}");
	NSArray *pinned = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(pinned), "the pin and its answer decode strictly");
	TGTestExpectTrue(&outcome, [pinned.firstObject[@"position"][@"is_pinned"] boolValue], "pinning announces a pinned position");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(pinned, @"p1")[@"@type"] isEqualToString:@"ok"], "toggleChatIsPinned answers ok");
	TGDemoSend(client, @"{\"@type\":\"addChatToList\",\"chat_id\":{ben_id},\"chat_list\":{\"@type\":\"chatListArchive\"},\"@extra\":\"a1\"}");
	NSArray *archived = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(archived), "the move and its answer decode strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(archived, @"updateChatPosition"), 2, "moving to the archive announces the leaving and the arriving position");
	TGTestExpectTrue(&outcome, [archived.firstObject[@"position"][@"order"] isEqualToString:@"0"], "the leaving position has order zero");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(archived, @"a1")[@"@type"] isEqualToString:@"ok"], "addChatToList answers ok");
	TGDemoSend(client, @"{\"@type\":\"readChatList\",\"chat_list\":{\"@type\":\"chatListMain\"},\"@extra\":\"r1\"}");
	NSArray *read = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(read), "the read marks and their answer decode strictly");
	TGTestExpectTrue(&outcome, TGDemoCountOf(read, @"updateChatReadInbox") > 0, "reading the main list announces the chats it reads");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(read, @"r1")[@"@type"] isEqualToString:@"ok"], "readChatList answers ok");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoEveryMockedAnswerDecodes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSArray<NSString *> *requests = @[
		@"{\"@type\":\"setTdlibParameters\",\"@extra\":\"a\"}",
		@"{\"@type\":\"getAuthorizationState\",\"@extra\":\"b\"}",
		@"{\"@type\":\"getMe\",\"@extra\":\"c\"}",
		@"{\"@type\":\"getUser\",\"user_id\":{anna_id},\"@extra\":\"d\"}",
		@"{\"@type\":\"getChat\",\"chat_id\":{anna_id},\"@extra\":\"e\"}",
		@"{\"@type\":\"getOption\",\"name\":\"poll_answer_count_max\",\"@extra\":\"f\"}",
		@"{\"@type\":\"getScopeNotificationSettings\",\"scope\":{\"@type\":\"notificationSettingsScopePrivateChats\"},\"@extra\":\"g\"}",
		@"{\"@type\":\"getAutosaveSettings\",\"@extra\":\"h\"}",
		@"{\"@type\":\"optimizeStorage\",\"@extra\":\"i\"}",
		@"{\"@type\":\"getMessage\",\"chat_id\":{anna_id},\"message_id\":{anna_first_message_id},\"@extra\":\"j\"}",
		@"{\"@type\":\"openChat\",\"chat_id\":{anna_id},\"@extra\":\"k\"}",
		@"{\"@type\":\"sendChatAction\",\"chat_id\":{anna_id},\"action\":{\"@type\":\"chatActionTyping\"},\"@extra\":\"l\"}",
		@"{\"@type\":\"closeChat\",\"chat_id\":{anna_id},\"@extra\":\"m\"}",
		@"{\"@type\":\"setOption\",\"name\":\"localization_target\",\"value\":{\"@type\":\"optionValueString\",\"value\":\"ios\"},\"@extra\":\"n\"}",
		@"{\"@type\":\"close\",\"@extra\":\"o\"}",
	];
	for (NSString *request in requests)
		TGDemoSend(client, request);
	NSArray *answers = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers), "every mocked answer and update decodes strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(answers, @"error"), 0, "no mocked request answers an error");
	NSString *extras = @"abcdefghijklmno";
	for (NSUInteger index = 0; index < extras.length; index++) {
		NSString *extra = [extras substringWithRange:NSMakeRange(index, 1)];
		TGTestExpectTrue(&outcome, TGDemoAnswerTo(answers, extra) != nil, "every request gets its answer");
	}
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoProfileAndAccountAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSArray<NSString *> *requests = @[
		@"{\"@type\":\"getUserFullInfo\",\"user_id\":{anna_id},\"@extra\":\"a\"}",
		@"{\"@type\":\"getUserProfilePhotos\",\"user_id\":{anna_id},\"offset\":0,\"limit\":10,\"@extra\":\"b\"}",
		@"{\"@type\":\"getContacts\",\"@extra\":\"c\"}",
		@"{\"@type\":\"searchUserByPhoneNumber\",\"phone_number\":\"+1 555 0102\",\"only_local\":false,\"@extra\":\"d\"}",
		@"{\"@type\":\"createPrivateChat\",\"user_id\":{anna_id},\"force\":false,\"@extra\":\"e\"}",
		@"{\"@type\":\"checkChatUsername\",\"chat_id\":{anna_id},\"username\":\"demo_anna\",\"@extra\":\"f\"}",
		@"{\"@type\":\"setName\",\"first_name\":\"Sam\",\"last_name\":\"Vale\",\"@extra\":\"g\"}",
		@"{\"@type\":\"setBio\",\"bio\":\"Demo bio.\",\"@extra\":\"h\"}",
		@"{\"@type\":\"setUsername\",\"username\":\"demo_sam\",\"@extra\":\"i\"}",
		@"{\"@type\":\"getActiveSessions\",\"@extra\":\"j\"}",
		@"{\"@type\":\"terminateSession\",\"session_id\":\"{second_session_id}\",\"@extra\":\"k\"}",
		@"{\"@type\":\"getAccountTtl\",\"@extra\":\"l\"}",
		@"{\"@type\":\"setAccountTtl\",\"ttl\":{\"@type\":\"accountTtl\",\"days\":365},\"@extra\":\"m\"}",
		@"{\"@type\":\"getUserPrivacySettingRules\",\"setting\":{\"@type\":\"userPrivacySettingShowStatus\"},\"@extra\":\"n\"}",
		@"{\"@type\":\"setUserPrivacySettingRules\",\"setting\":{\"@type\":\"userPrivacySettingShowStatus\"},\"rules\":{\"@type\":\"userPrivacySettingRules\",\"rules\":[{\"@type\":\"userPrivacySettingRuleAllowAll\"}]},\"@extra\":\"o\"}",
		@"{\"@type\":\"getBlockedMessageSenders\",\"block_list\":{\"@type\":\"blockListMain\"},\"offset\":0,\"limit\":10,\"@extra\":\"p\"}",
		@"{\"@type\":\"getPasswordState\",\"@extra\":\"q\"}",
		@"{\"@type\":\"getStorageStatistics\",\"chat_limit\":10,\"@extra\":\"r\"}",
		@"{\"@type\":\"getNetworkStatistics\",\"only_current\":false,\"@extra\":\"s\"}",
		@"{\"@type\":\"getAutoDownloadSettingsPresets\",\"@extra\":\"t\"}",
		@"{\"@type\":\"getPremiumState\",\"@extra\":\"u\"}",
		@"{\"@type\":\"getCountryCode\",\"@extra\":\"v\"}",
		@"{\"@type\":\"getProxies\",\"@extra\":\"w\"}",
		@"{\"@type\":\"importContacts\",\"contacts\":[],\"@extra\":\"x\"}",
		@"{\"@type\":\"getMe\",\"@extra\":\"y\"}",
	];
	for (NSString *request in requests)
		TGDemoSend(client, request);
	NSArray *answers = TGDemoDrain(client);
	TGDemoSend(client, @"{\"@type\":\"getActiveSessions\",\"@extra\":\"z\"}");
	NSArray *after = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers), "every profile, account and contact answer decodes strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(answers, @"error"), 1, "importContacts is the only unmocked request");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"x")[@"code"] integerValue], 501, "importContacts answers 501");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"a")[@"@type"] isEqualToString:@"userFullInfo"], "a user's full info is the scenario's profile");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"c")[@"total_count"] integerValue], (NSInteger)TGDemoManifestContactCount, "every user marked as a contact is listed");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"d")[@"id"] longLongValue], 1000002, "a phone number finds its user");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"e")[@"@type"] isEqualToString:@"chat"], "a private chat with a known user is returned");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"y")[@"first_name"] isEqualToString:@"Sam"], "setName changes the account that getMe returns");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(answers, @"j")[@"sessions"] count], (NSInteger)TGDemoManifestSessionCount, "the account lists every session in the scenario");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(after, @"z")[@"sessions"] count], (NSInteger)TGDemoManifestSessionCount - 1, "terminateSession removes the session from the list");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"n")[@"@type"] isEqualToString:@"userPrivacySettingRules"], "the status privacy rule is the scenario's");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"l")[@"days"] integerValue], (NSInteger)TGDemoManifestAccountTtlDays, "the account self-destruct period is the scenario's");
	td_json_client_destroy(client);
	return outcome;
}

static NSString *TGDemoStickerFileRequest(void) {
	return @"{\"@type\":\"getFile\",\"file_id\":{sticker_file_id},\"@extra\":\"g\"}";
}

static TGTestOutcome TGDemoStickersAndFilesAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSArray<NSString *> *requests = @[
		@"{\"@type\":\"getInstalledStickerSets\",\"sticker_type\":{\"@type\":\"stickerTypeRegular\"},\"@extra\":\"a\"}",
		@"{\"@type\":\"getInstalledStickerSets\",\"sticker_type\":{\"@type\":\"stickerTypeMask\"},\"@extra\":\"b\"}",
		@"{\"@type\":\"getRecentStickers\",\"is_attached\":false,\"@extra\":\"c\"}",
		@"{\"@type\":\"getFavoriteStickers\",\"@extra\":\"d\"}",
		@"{\"@type\":\"getGreetingStickers\",\"@extra\":\"e\"}",
		@"{\"@type\":\"getSavedAnimations\",\"@extra\":\"f\"}",
		TGDemoStickerFileRequest(),
		@"{\"@type\":\"downloadFile\",\"file_id\":{sticker_download_file_id},\"priority\":1,\"offset\":0,\"limit\":0,\"synchronous\":false,\"@extra\":\"h\"}",
		@"{\"@type\":\"cancelDownloadFile\",\"file_id\":{sticker_download_file_id},\"only_if_pending\":false,\"@extra\":\"i\"}",
		@"{\"@type\":\"getFile\",\"file_id\":{missing_id},\"@extra\":\"j\"}",
	];
	for (NSString *request in requests)
		TGDemoSend(client, request);
	NSArray *answers = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers), "every sticker and file answer decodes strictly");
	NSArray *sets = TGDemoAnswerTo(answers, @"a")[@"sets"];
	TGTestExpectEqualInteger(&outcome, (NSInteger)sets.count, 1, "the regular sticker set is installed");
	TGTestExpectTrue(&outcome, [sets.firstObject[@"name"] isEqualToString:@"demo_faces"], "the installed set is demo_faces");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"b")[@"total_count"] integerValue], 0, "no mask sets are installed");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"g")[@"id"] integerValue], [TGDemoParse(TGDemoFill(TGDemoStickerFileRequest()))[@"file_id"] integerValue], "a sticker file is found by id");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"g")[@"local"][@"path"] hasPrefix:@"/"], "a sticker file's path is absolute inside the bundle");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"h")[@"local"][@"is_downloading_completed"] boolValue], "a download answers with a completed file");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"i")[@"@type"] isEqualToString:@"ok"], "cancelDownloadFile answers ok");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"j")[@"code"] integerValue], 404, "an unknown file answers 404");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(answers, @"error"), 1, "only the unknown file answers an error");
	td_json_client_destroy(client);
	return outcome;
}

static NSArray *TGDemoRequest(void *client, NSString *request) {
	TGDemoSend(client, request);
	return TGDemoDrain(client);
}

static TGTestOutcome TGDemoGroupsFoldersAndReactionsAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	NSArray *started = TGDemoRequest(client, @"{\"@type\":\"setTdlibParameters\",\"@extra\":\"p\"}");
	NSMutableArray *answers = [NSMutableArray array];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getSupergroup\",\"supergroup_id\":{design_crit_supergroup_id},\"@extra\":\"a\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getSupergroupFullInfo\",\"supergroup_id\":{design_crit_supergroup_id},\"@extra\":\"b\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getSupergroupMembers\",\"supergroup_id\":{design_crit_supergroup_id},\"filter\":{\"@type\":\"supergroupMembersFilterRecent\"},\"offset\":0,\"limit\":200,\"@extra\":\"c\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getBasicGroup\",\"basic_group_id\":{weekend_hikers_group_id},\"@extra\":\"d\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getBasicGroupFullInfo\",\"basic_group_id\":{weekend_hikers_group_id},\"@extra\":\"e\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getChatMember\",\"chat_id\":{weekend_hikers_id},\"member_id\":{\"@type\":\"messageSenderUser\",\"user_id\":{anna_id}},\"@extra\":\"f\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getChatAdministrators\",\"chat_id\":{weekend_hikers_id},\"@extra\":\"g\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getChatFolder\",\"chat_folder_id\":{work_folder_id},\"@extra\":\"h\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getMessageAvailableReactions\",\"chat_id\":{anna_id},\"message_id\":{anna_first_message_id},\"row_size\":7,\"@extra\":\"i\"}")];
	[answers addObjectsFromArray:TGDemoRequest(client, @"{\"@type\":\"getChatActiveStories\",\"chat_id\":{anna_id},\"@extra\":\"j\"}")];
	NSArray *opened = TGDemoRequest(client, @"{\"@type\":\"openChat\",\"chat_id\":{anna_id},\"@extra\":\"k\"}");
	td_json_client_destroy(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(started), "the startup updates decode strictly");
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers), "every group, folder, reaction and story answer decodes strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(started, @"updateChatFolders"), 1, "the folder list is announced at startup");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(answers, @"error"), 0, "no group, folder, reaction or story request answers an error");
	TGTestExpectTrue(&outcome, ![TGDemoAnswerTo(answers, @"a")[@"is_channel"] boolValue], "the Design Crit supergroup is not a channel");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"c")[@"total_count"] integerValue], (NSInteger)TGDemoChatFact(-1000001700001)->members, "the supergroup lists its sample members");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(answers, @"e")[@"members"] count], (NSInteger)TGDemoChatFact(-2000001)->members, "the basic group full info lists the same members");
	TGTestExpectTrue(&outcome, [[TGDemoAnswerTo(answers, @"f")[@"status"] objectForKey:@"@type"] isEqualToString:@"chatMemberStatusMember"], "a basic group member other than the creator has the member status");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(answers, @"g")[@"administrators"] count], 1, "the basic group lists its creator as the only administrator");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(answers, @"h")[@"included_chat_ids"] count], (NSInteger)TGDemoManifestFolderChatCount, "the Work folder includes the chats marked for it");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(answers, @"i")[@"top_reactions"] count], (NSInteger)TGDemoManifestTopReactionCount, "every scenario reaction is offered on a message");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"j")[@"@type"] isEqualToString:@"chatActiveStories"], "a chat without stories answers an empty story list");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(opened, @"updateChatAction"), 1, "opening the chat with a typing contact announces the typing action");
	return outcome;
}

static TGTestOutcome TGDemoMessageActionsAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSMutableArray *everything = [NSMutableArray array];
	NSArray *pinned = TGDemoRequest(client, @"{\"@type\":\"getChatPinnedMessage\",\"chat_id\":{anna_id},\"@extra\":\"a\"}");
	NSArray *found = TGDemoRequest(client, @"{\"@type\":\"searchChatMessages\",\"chat_id\":{anna_id},\"query\":\"\",\"from_message_id\":0,\"offset\":0,\"limit\":50,\"filter\":{\"@type\":\"searchMessagesFilterPinned\"},\"@extra\":\"b\"}");
	NSArray *sent = TGDemoRequest(client, @"{\"@type\":\"sendMessage\",\"chat_id\":{anna_id},\"input_message_content\":{\"@type\":\"inputMessageText\",\"text\":{\"@type\":\"formattedText\",\"text\":\"Draft line\",\"entities\":[]},\"clear_draft\":false},\"@extra\":\"c\"}");
	NSString *ownID = [TGDemoAnswerTo(sent, @"c")[@"id"] stringValue];
	NSArray *searched = TGDemoRequest(client, @"{\"@type\":\"searchMessages\",\"chat_list\":{\"@type\":\"chatListMain\"},\"query\":\"Draft line\",\"offset\":\"\",\"limit\":50,\"@extra\":\"d\"}");
	NSArray *edited = TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"editMessageText\",\"chat_id\":{anna_id},\"message_id\":%@,\"input_message_content\":{\"@type\":\"inputMessageText\",\"text\":{\"@type\":\"formattedText\",\"text\":\"Draft line, edited\",\"entities\":[]},\"clear_draft\":false},\"@extra\":\"e\"}", ownID]);
	NSArray *reacted = TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"addMessageReaction\",\"chat_id\":{anna_id},\"message_id\":%@,\"reaction_type\":{\"@type\":\"reactionTypeEmoji\",\"emoji\":\"👍\"},\"is_big\":false,\"update_recent_reactions\":false,\"@extra\":\"f\"}", ownID]);
	NSArray *forwarded = TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"forwardMessages\",\"chat_id\":{ben_id},\"from_chat_id\":{anna_id},\"message_ids\":[%lld],\"send_copy\":false,\"remove_caption\":false,\"@extra\":\"g\"}", TGDemoChatFact(1000002)->last_message_id]);
	NSArray *deleted = TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"deleteMessages\",\"chat_id\":{anna_id},\"message_ids\":[%@],\"revoke\":true,\"@extra\":\"h\"}", ownID]);
	NSArray *gone = TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"getMessage\",\"chat_id\":{anna_id},\"message_id\":%@,\"@extra\":\"i\"}", ownID]);
	NSNumber *pollID = nil;
	for (NSString *line in TGDemoScenarioLines(@"messages")) {
		NSDictionary *message = TGDemoParse(line);
		if ([message[@"chat_id"] longLongValue] == -1000001700001 && [message[@"content"][@"@type"] isEqualToString:@"messagePoll"]) {
			pollID = message[@"id"];
			break;
		}
	}
	NSArray *voted = TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"setPollAnswer\",\"chat_id\":{design_crit_id},\"message_id\":%@,\"option_ids\":[1],\"@extra\":\"j\"}", pollID ?: @0]);
	NSArray *unpinned = TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"unpinChatMessage\",\"chat_id\":{anna_id},\"message_id\":%@,\"@extra\":\"k\"}", [TGDemoAnswerTo(pinned, @"a")[@"id"] stringValue] ?: @"0"]);
	NSArray *nonePinned = TGDemoRequest(client, @"{\"@type\":\"getChatPinnedMessage\",\"chat_id\":{anna_id},\"@extra\":\"l\"}");
	td_json_client_destroy(client);
	for (NSArray *batch in @[pinned, found, sent, searched, edited, reacted, forwarded, deleted, gone, voted, unpinned, nonePinned])
		[everything addObjectsFromArray:batch];
	TGTestExpectTrue(&outcome, TGDemoAllDecode(everything), "every message action answer and update decodes strictly");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(pinned, @"a")[@"is_pinned"] boolValue], "the pinned message of Anna's chat is marked as pinned");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(found, @"b")[@"total_count"] integerValue], 1, "the pinned filter finds the one pinned message in the chat");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(searched, @"d")[@"total_count"] integerValue], 1, "search finds the one sent message with that text");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(edited, @"updateMessageContent"), 1, "editing the own message announces its new content");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(edited, @"e")[@"content"][@"text"][@"text"] isEqualToString:@"Draft line, edited"], "the edit answer carries the new text");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(reacted, @"updateMessageInteractionInfo"), 1, "a reaction announces the message's interaction info");
	TGTestExpectEqualInteger(&outcome, [[TGDemoAnswerTo(forwarded, @"g")[@"messages"] firstObject][@"chat_id"] longLongValue], 1000003, "the forwarded copy lands in the target chat");
	TGTestExpectTrue(&outcome, [[TGDemoAnswerTo(forwarded, @"g")[@"messages"] firstObject][@"forward_info"][@"@type"] isEqualToString:@"messageForwardInfo"], "the forwarded copy names its origin");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(deleted, @"updateDeleteMessages"), 1, "deleting the own message announces the deletion");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(gone, @"i")[@"code"] integerValue], 404, "the deleted message is no longer found");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(voted, @"updateMessageContent"), 1, "answering a poll announces the poll's new content");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(unpinned, @"updateMessageIsPinned"), 1, "unpinning announces the message is no longer pinned");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(nonePinned, @"l")[@"code"] integerValue], 404, "a chat with no pinned message answers 404");
	return outcome;
}

static TGTestOutcome TGDemoSavedMessagesAndLinksAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSMutableArray *answers = [NSMutableArray array];
	NSArray *topics = TGDemoRequest(client, @"{\"@type\":\"loadSavedMessagesTopics\",\"limit\":10,\"@extra\":\"a\"}");
	[answers addObjectsFromArray:topics];
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(topics, @"updateSavedMessagesTopic"), (NSInteger)TGDemoManifestSavedTopicCount, "loading the Saved Messages topics announces every topic from the scenario");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(topics, @"updateSavedMessagesTopicCount"), 1, "the topic count comes with the first page");
	TGTestExpectTrue(&outcome, [[TGDemoAnswerTo(topics, @"a") objectForKey:@"@type"] isEqualToString:@"ok"], "the topic load answers ok");
	NSArray *again = TGDemoRequest(client, @"{\"@type\":\"loadSavedMessagesTopics\",\"limit\":10,\"@extra\":\"b\"}");
	[answers addObjectsFromArray:again];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(again, @"b")[@"code"] integerValue], 404, "a second topic load finds every topic already announced");
	NSArray *anna = TGDemoRequest(client, @"{\"@type\":\"getSavedMessagesTopicHistory\",\"saved_messages_topic_id\":{anna_id},\"from_message_id\":0,\"offset\":0,\"limit\":10,\"@extra\":\"c\"}");
	[answers addObjectsFromArray:anna];
	NSDictionary *annaPage = TGDemoAnswerTo(anna, @"c");
	TGTestExpectEqualInteger(&outcome, [annaPage[@"total_count"] integerValue], (NSInteger)TGDemoSavedTopicFact(1000002)->messages, "the Anna topic counts its saved messages");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[annaPage[@"messages"] count], (NSInteger)TGDemoSavedTopicFact(1000002)->messages, "the Anna topic history returns every message");
	TGTestExpectEqualInteger(&outcome, [[annaPage[@"messages"] firstObject][@"topic_id"][@"saved_messages_topic_id"] integerValue], 1000002, "the history holds only that topic");
	NSArray *notes = TGDemoRequest(client, @"{\"@type\":\"getSavedMessagesTopicHistory\",\"saved_messages_topic_id\":{notes_topic_id},\"from_message_id\":0,\"offset\":0,\"limit\":10,\"@extra\":\"d\"}");
	[answers addObjectsFromArray:notes];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(notes, @"d")[@"total_count"] integerValue], (NSInteger)TGDemoSavedTopicFact(1000001)->messages, "the My Notes topic counts its messages");
	NSArray *preview = TGDemoRequest(client, @"{\"@type\":\"getLinkPreview\",\"text\":{\"@type\":\"formattedText\",\"text\":\"https://example.com\",\"entities\":[]},\"link_preview_options\":null,\"@extra\":\"e\"}");
	[answers addObjectsFromArray:preview];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(preview, @"e")[@"code"] integerValue], 404, "a text without a link preview answers 404");
	NSArray *reaction = TGDemoRequest(client, @"{\"@type\":\"getEmojiReaction\",\"emoji\":\"👍\",\"@extra\":\"f\"}");
	[answers addObjectsFromArray:reaction];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(reaction, @"f")[@"code"] integerValue], 404, "an emoji reaction the scenario does not carry answers 404");
	NSArray *network = TGDemoRequest(client, @"{\"@type\":\"setNetworkType\",\"type\":{\"@type\":\"networkTypeWiFi\"},\"@extra\":\"g\"}");
	[answers addObjectsFromArray:network];
	TGTestExpectTrue(&outcome, [[TGDemoAnswerTo(network, @"g") objectForKey:@"@type"] isEqualToString:@"ok"], "setNetworkType answers ok");
	NSArray *contacts = TGDemoRequest(client, @"{\"@type\":\"getImportedContactCount\",\"@extra\":\"h\"}");
	[answers addObjectsFromArray:contacts];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(contacts, @"h")[@"count"] integerValue], (NSInteger)TGDemoManifestContactCount, "the imported contact count is the contacts in the scenario");
	NSArray *userLink = TGDemoRequest(client, @"{\"@type\":\"getUserLink\",\"@extra\":\"i\"}");
	[answers addObjectsFromArray:userLink];
	TGTestExpectTrue(&outcome, [[TGDemoAnswerTo(userLink, @"i")[@"url"] description] isEqualToString:@"https://t.me/demo_me"], "the user link is the account's username link");
	NSArray *bots = TGDemoRequest(client, @"{\"@type\":\"getRecentInlineBots\",\"@extra\":\"j\"}");
	[answers addObjectsFromArray:bots];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(bots, @"j")[@"total_count"] integerValue], 0, "the scenario has no recent inline bots");
	NSArray *stories = TGDemoRequest(client, @"{\"@type\":\"loadActiveStories\",\"story_list\":{\"@type\":\"storyListMain\"},\"@extra\":\"k\"}");
	[answers addObjectsFromArray:stories];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(stories, @"k")[@"code"] integerValue], 404, "the scenario has no active stories, so none are left to load");
	NSArray *publicLink = TGDemoRequest(client, @"{\"@type\":\"getInternalLink\",\"type\":{\"@type\":\"internalLinkTypePublicChat\",\"chat_username\":\"demo_anna\",\"draft_text\":\"\",\"open_profile\":false},\"is_http\":true,\"@extra\":\"l\"}");
	[answers addObjectsFromArray:publicLink];
	TGTestExpectTrue(&outcome, [[TGDemoAnswerTo(publicLink, @"l")[@"url"] description] isEqualToString:@"https://t.me/demo_anna"], "a public chat link is the t.me address of its username");
	NSArray *proxyLink = TGDemoRequest(client, @"{\"@type\":\"getInternalLink\",\"type\":{\"@type\":\"internalLinkTypeProxy\",\"proxy\":{\"@type\":\"proxy\",\"server\":\"203.0.113.7\",\"port\":443,\"is_enabled\":false,\"last_used_date\":0,\"type\":{\"@type\":\"proxyTypeMtproto\",\"secret\":\"ee0102\"}}},\"is_http\":false,\"@extra\":\"m\"}");
	[answers addObjectsFromArray:proxyLink];
	TGTestExpectTrue(&outcome, [[TGDemoAnswerTo(proxyLink, @"m")[@"url"] description] isEqualToString:@"tg://proxy?server=203.0.113.7&port=443&secret=ee0102"], "an MTProto proxy link carries the server, port and secret of the request");
	NSArray *unmocked = TGDemoRequest(client, @"{\"@type\":\"getInternalLink\",\"type\":{\"@type\":\"internalLinkTypeStickerSet\",\"sticker_set_name\":\"demo\"},\"is_http\":true,\"@extra\":\"n\"}");
	[answers addObjectsFromArray:unmocked];
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(unmocked, @"n")[@"code"] integerValue], 501, "a link type the demo does not mock answers 501, not 404");
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers), "every new answer and update decodes strictly");
	td_json_client_destroy(client);
	return outcome;
}

static NSString *TGDemoMediaDirectory(void) {
	return @TG_DEMO_MEDIA_DIRECTORY;
}

static void TGDemoCollectSmallFiles(id node, NSMutableDictionary *files) {
	if ([node isKindOfClass:NSArray.class]) {
		for (id child in node)
			TGDemoCollectSmallFiles(child, files);
	} else if ([node isKindOfClass:NSDictionary.class]) {
		NSDictionary *small = node[@"small"];
		if ([small isKindOfClass:NSDictionary.class] && [small[@"@type"] isEqualToString:@"file"])
			files[small[@"id"]] = small;
		for (id child in [node allValues])
			TGDemoCollectSmallFiles(child, files);
	}
}

static NSArray *TGDemoUserAndChatAnswers(void *client) {
	NSMutableArray *answers = [NSMutableArray array];
	for (NSString *line in TGDemoScenarioLines(@"users")) {
		NSNumber *userID = TGDemoParse(line)[@"id"];
		[answers addObjectsFromArray:TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"getUser\",\"user_id\":%@,\"@extra\":\"user-%@\"}", userID, userID])];
	}
	for (NSString *line in TGDemoScenarioLines(@"chats")) {
		NSNumber *chatID = TGDemoParse(line)[@"id"];
		[answers addObjectsFromArray:TGDemoRequest(client, [NSString stringWithFormat:@"{\"@type\":\"getChat\",\"chat_id\":%@,\"@extra\":\"chat-%@\"}", chatID, chatID])];
	}
	return answers;
}

static TGTestOutcome TGDemoAvatarsResolveToBundledFiles(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSArray *answers = TGDemoUserAndChatAnswers(client);
	NSMutableDictionary *smalls = [NSMutableDictionary dictionary];
	for (NSDictionary *reply in answers) {
		if (reply[@"@extra"])
			TGDemoCollectSmallFiles(reply, smalls);
	}
	NSMutableArray *downloads = [NSMutableArray array];
	for (NSDictionary *small in smalls.allValues) {
		NSString *request = [NSString stringWithFormat:@"{\"@type\":\"downloadFile\",\"file_id\":%@,\"priority\":1,\"offset\":0,\"limit\":0,\"synchronous\":true,\"@extra\":\"file-%@\"}", small[@"id"], small[@"id"]];
		[downloads addObjectsFromArray:TGDemoRequest(client, request)];
	}
	td_json_client_destroy(client);
	NSString *media = TGDemoMediaDirectory();
	NSFileManager *fm = NSFileManager.defaultManager;
	NSInteger bundled = 0;
	NSInteger completed = 0;
	for (NSDictionary *small in smalls.allValues) {
		NSDictionary *local = small[@"local"];
		NSString *path = local[@"path"];
		if ([path hasPrefix:@"/"] && [local[@"is_downloading_completed"] boolValue] && [fm fileExistsAtPath:[media stringByAppendingPathComponent:path.lastPathComponent]])
			bundled++;
		NSDictionary *answer = TGDemoAnswerTo(downloads, [NSString stringWithFormat:@"file-%@", small[@"id"]]);
		NSDictionary *answered = answer[@"local"];
		NSString *answeredPath = answered[@"path"];
		if ([answer[@"@type"] isEqualToString:@"file"] && [answered[@"is_downloading_completed"] boolValue] && [fm fileExistsAtPath:[media stringByAppendingPathComponent:answeredPath.lastPathComponent]])
			completed++;
	}
	TGTestExpectEqualInteger(&outcome, (NSInteger)smalls.count, (NSInteger)(TGDemoManifestUserCount + TGDemoManifestGroupCount), "every user and group has one small avatar file, shared with the private chats");
	TGTestExpectEqualInteger(&outcome, bundled, (NSInteger)smalls.count, "every avatar in getUser or getChat is an absolute, completed path to a JPEG in demo/media");
	TGTestExpectEqualInteger(&outcome, completed, (NSInteger)smalls.count, "every avatar's downloadFile answers a completed file in demo/media");
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers) && TGDemoAllDecode(downloads), "every user, chat and download answer decodes strictly");
	return outcome;
}

static TGTestOutcome TGDemoPrivateChatsShowTheirProfilePhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	NSArray *answers = TGDemoUserAndChatAnswers(client);
	td_json_client_destroy(client);
	NSNumber *account = TGDemoParse(TGDemoScenarioLines(@"users").firstObject)[@"id"];
	NSInteger privateChats = 0;
	NSInteger matched = 0;
	for (NSString *line in TGDemoScenarioLines(@"chats")) {
		NSDictionary *chat = TGDemoParse(line);
		NSDictionary *type = chat[@"type"];
		NSNumber *userID = type[@"user_id"];
		if (![type[@"@type"] isEqualToString:@"chatTypePrivate"] || [userID isEqualToNumber:account])
			continue;
		privateChats++;
		NSDictionary *chatAnswer = TGDemoAnswerTo(answers, [NSString stringWithFormat:@"chat-%@", chat[@"id"]]);
		NSDictionary *profile = TGDemoAnswerTo(answers, [NSString stringWithFormat:@"user-%@", userID])[@"profile_photo"][@"small"];
		NSNumber *photoID = chatAnswer[@"photo"][@"small"][@"id"];
		if (profile && [photoID isEqualToNumber:profile[@"id"]])
			matched++;
	}
	TGTestExpectTrue(&outcome, privateChats > 0, "the scenario has private chats to check");
	TGTestExpectEqualInteger(&outcome, matched, privateChats, "every private chat's photo is its user's profile photo, by file id");
	TGTestExpectTrue(&outcome, TGDemoAnswerTo(answers, [NSString stringWithFormat:@"chat-%@", account])[@"photo"] == nil, "the account's own Saved Messages chat has no photo");
	return outcome;
}

const TGTestCaseEntry TGDemoScenarioCases[] = {
	{"demo_scenario_objects_decode_strictly", TGDemoScenarioObjectsDecodeStrictly},
	{"demo_startup_reaches_ready_state", TGDemoStartupReachesReadyState},
	{"demo_chat_lists_announce_then_end", TGDemoChatListsAnnounceThenEnd},
	{"demo_history_pages_newest_first", TGDemoHistoryPagesNewestFirst},
	{"demo_send_announces_answers_then_confirms", TGDemoSendAnnouncesThenAnswersThenConfirms},
	{"demo_view_messages_clears_unread", TGDemoViewMessagesClearsUnread},
	{"demo_every_mocked_answer_decodes", TGDemoEveryMockedAnswerDecodes},
	{"demo_profile_and_account_answer", TGDemoProfileAndAccountAnswer},
	{"demo_stickers_and_files_answer", TGDemoStickersAndFilesAnswer},
	{"demo_groups_folders_and_reactions_answer", TGDemoGroupsFoldersAndReactionsAnswer},
	{"demo_message_actions_answer", TGDemoMessageActionsAnswer},
	{"demo_chat_list_actions_answer", TGDemoChatListActionsAnswer},
	{"demo_saved_messages_and_links_answer", TGDemoSavedMessagesAndLinksAnswer},
	{"demo_avatars_resolve_to_bundled_files", TGDemoAvatarsResolveToBundledFiles},
	{"demo_private_chats_show_their_profile_photo", TGDemoPrivateChatsShowTheirProfilePhoto},
};

const size_t TGDemoScenarioCaseCount = sizeof(TGDemoScenarioCases) / sizeof(TGDemoScenarioCases[0]);
