#import "tg_demo_tests.h"
#import "TDError.h"
#import <Foundation/Foundation.h>
#import <string.h>

NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

void *td_json_client_create(void);
void td_json_client_send(void *client, const char *request);
const char *td_json_client_receive(void *client, double timeout);
void td_json_client_destroy(void *client);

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

static TGTestOutcome TGDemoScenarioObjectsDecodeStrictly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSInteger total = 0;
	NSInteger failures = 0;
	for (NSString *name in @[@"users", @"chats", @"messages", @"options", @"settings", @"profile", @"account", @"stickers"]) {
		for (NSString *line in TGDemoScenarioLines(name)) {
			total++;
			if (!TGDemoDecodes(TGDemoParse(line)))
				failures++;
		}
	}
	TGTestExpectEqualInteger(&outcome, failures, 0, "every scenario object decodes through its generated class");
	TGTestExpectEqualInteger(&outcome, total, 89, "the scenario holds 7 users, 7 chats, 40 messages, 11 options, 5 settings, 7 profiles, 11 account objects and 1 sticker set");
	return outcome;
}

static TGTestOutcome TGDemoStartupReachesReadyState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	NSArray *first = TGDemoDrain(client);
	td_json_client_send(client, "{\"@type\":\"setTdlibParameters\",\"@extra\":\"p1\"}");
	NSArray *after = TGDemoDrain(client);
	TGTestExpectEqualInteger(&outcome, (NSInteger)first.count, 1, "a new client starts with one update");
	TGTestExpectTrue(&outcome, TGDemoAllDecode(after), "every startup update and answer decodes strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(after, @"updateOption"), 11, "the options from the scenario are announced");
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
	td_json_client_send(client, "{\"@type\":\"loadChats\",\"chat_list\":{\"@type\":\"chatListMain\"},\"limit\":50,\"@extra\":\"l1\"}");
	NSArray *loaded = TGDemoDrain(client);
	td_json_client_send(client, "{\"@type\":\"loadChats\",\"chat_list\":{\"@type\":\"chatListMain\"},\"limit\":50,\"@extra\":\"l2\"}");
	NSArray *ended = TGDemoDrain(client);
	td_json_client_send(client, "{\"@type\":\"getChats\",\"chat_list\":{\"@type\":\"chatListMain\"},\"limit\":50,\"@extra\":\"g1\"}");
	NSArray *listed = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(loaded), "the main list's announcements decode strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(loaded, @"updateNewChat"), 6, "the main list announces six chats");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(loaded, @"l1")[@"@type"] isEqualToString:@"ok"], "the first loadChats answers ok");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(ended, @"l2")[@"code"] integerValue], 404, "the second loadChats answers 404 at the end of the list");
	NSArray *chatIDs = TGDemoAnswerTo(listed, @"g1")[@"chat_ids"];
	TGTestExpectEqualInteger(&outcome, (NSInteger)chatIDs.count, 6, "getChats lists the six announced chats");
	TGTestExpectEqualInteger(&outcome, [chatIDs.firstObject longLongValue], 1000004, "the pinned chat comes first");
	td_json_client_send(client, "{\"@type\":\"loadChats\",\"chat_list\":{\"@type\":\"chatListArchive\"},\"limit\":50,\"@extra\":\"a1\"}");
	NSArray *archived = TGDemoDrain(client);
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(archived, @"updateNewChat"), 1, "the archive announces one chat");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoHistoryPagesNewestFirst(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	td_json_client_send(client, "{\"@type\":\"getChatHistory\",\"chat_id\":1000002,\"from_message_id\":0,\"offset\":0,\"limit\":5,\"only_local\":false,\"@extra\":\"h1\"}");
	NSArray *newest = TGDemoAnswerTo(TGDemoDrain(client), @"h1")[@"messages"];
	TGTestExpectEqualInteger(&outcome, (NSInteger)newest.count, 5, "a page holds the requested limit");
	TGTestExpectEqualInteger(&outcome, [newest.firstObject[@"id"] longLongValue], 12582912, "a page from the last message starts with the newest");
	td_json_client_send(client, "{\"@type\":\"getChatHistory\",\"chat_id\":1000002,\"from_message_id\":8388608,\"offset\":0,\"limit\":3,\"only_local\":false,\"@extra\":\"h2\"}");
	NSDictionary *older = TGDemoAnswerTo(TGDemoDrain(client), @"h2");
	NSArray *olderMessages = older[@"messages"];
	TGTestExpectEqualInteger(&outcome, [older[@"total_count"] integerValue], 12, "the total counts every message in the chat");
	TGTestExpectEqualInteger(&outcome, [olderMessages.firstObject[@"id"] longLongValue], 8388608, "a page from a message includes that message first");
	td_json_client_send(client, "{\"@type\":\"getChatHistory\",\"chat_id\":999,\"from_message_id\":0,\"offset\":0,\"limit\":5,\"only_local\":false,\"@extra\":\"h3\"}");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(TGDemoDrain(client), @"h3")[@"code"] integerValue], 404, "history of an unknown chat answers 404");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoSendAnnouncesThenAnswersThenConfirms(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoDrain(client);
	td_json_client_send(client, "{\"@type\":\"sendMessage\",\"chat_id\":1000002,\"input_message_content\":{\"@type\":\"inputMessageText\",\"text\":{\"@type\":\"formattedText\",\"text\":\"Test send\",\"entities\":[]},\"clear_draft\":false},\"@extra\":\"m1\"}");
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
	td_json_client_send(client, "{\"@type\":\"getChatHistory\",\"chat_id\":1000002,\"from_message_id\":0,\"offset\":0,\"limit\":1,\"only_local\":false,\"@extra\":\"h1\"}");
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
	td_json_client_send(client, "{\"@type\":\"viewMessages\",\"chat_id\":1000002,\"message_ids\":[12582912],\"force_read\":true,\"@extra\":\"v1\"}");
	NSArray *viewed = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(viewed), "the read update and the answer decode strictly");
	NSDictionary *read = viewed.count > 0 ? viewed[0] : nil;
	TGTestExpectTrue(&outcome, [read[@"@type"] isEqualToString:@"updateChatReadInbox"], "viewing announces the read inbox");
	TGTestExpectEqualInteger(&outcome, [read[@"unread_count"] integerValue], 0, "the unread count drops to zero");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(viewed, @"v1")[@"@type"] isEqualToString:@"ok"], "viewMessages answers ok");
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
		@"{\"@type\":\"getUser\",\"user_id\":1000002,\"@extra\":\"d\"}",
		@"{\"@type\":\"getChat\",\"chat_id\":1000002,\"@extra\":\"e\"}",
		@"{\"@type\":\"getOption\",\"name\":\"poll_answer_count_max\",\"@extra\":\"f\"}",
		@"{\"@type\":\"getScopeNotificationSettings\",\"scope\":{\"@type\":\"notificationSettingsScopePrivateChats\"},\"@extra\":\"g\"}",
		@"{\"@type\":\"getAutosaveSettings\",\"@extra\":\"h\"}",
		@"{\"@type\":\"optimizeStorage\",\"@extra\":\"i\"}",
		@"{\"@type\":\"getMessage\",\"chat_id\":1000002,\"message_id\":1048576,\"@extra\":\"j\"}",
		@"{\"@type\":\"openChat\",\"chat_id\":1000002,\"@extra\":\"k\"}",
		@"{\"@type\":\"sendChatAction\",\"chat_id\":1000002,\"action\":{\"@type\":\"chatActionTyping\"},\"@extra\":\"l\"}",
		@"{\"@type\":\"closeChat\",\"chat_id\":1000002,\"@extra\":\"m\"}",
		@"{\"@type\":\"setOption\",\"name\":\"localization_target\",\"value\":{\"@type\":\"optionValueString\",\"value\":\"ios\"},\"@extra\":\"n\"}",
		@"{\"@type\":\"close\",\"@extra\":\"o\"}",
	];
	for (NSString *request in requests)
		td_json_client_send(client, request.UTF8String);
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
		@"{\"@type\":\"getUserFullInfo\",\"user_id\":1000002,\"@extra\":\"a\"}",
		@"{\"@type\":\"getUserProfilePhotos\",\"user_id\":1000002,\"offset\":0,\"limit\":10,\"@extra\":\"b\"}",
		@"{\"@type\":\"getContacts\",\"@extra\":\"c\"}",
		@"{\"@type\":\"searchUserByPhoneNumber\",\"phone_number\":\"+1 555 0102\",\"only_local\":false,\"@extra\":\"d\"}",
		@"{\"@type\":\"createPrivateChat\",\"user_id\":1000002,\"force\":false,\"@extra\":\"e\"}",
		@"{\"@type\":\"checkChatUsername\",\"chat_id\":1000002,\"username\":\"demo_anna\",\"@extra\":\"f\"}",
		@"{\"@type\":\"setName\",\"first_name\":\"Sam\",\"last_name\":\"Vale\",\"@extra\":\"g\"}",
		@"{\"@type\":\"setBio\",\"bio\":\"Demo bio.\",\"@extra\":\"h\"}",
		@"{\"@type\":\"setUsername\",\"username\":\"demo_sam\",\"@extra\":\"i\"}",
		@"{\"@type\":\"getActiveSessions\",\"@extra\":\"j\"}",
		@"{\"@type\":\"terminateSession\",\"session_id\":\"5100002\",\"@extra\":\"k\"}",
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
		td_json_client_send(client, request.UTF8String);
	NSArray *answers = TGDemoDrain(client);
	td_json_client_send(client, "{\"@type\":\"getActiveSessions\",\"@extra\":\"z\"}");
	NSArray *after = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers), "every profile, account and contact answer decodes strictly");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(answers, @"error"), 1, "importContacts is the only unmocked request");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"x")[@"code"] integerValue], 501, "importContacts answers 501");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"a")[@"@type"] isEqualToString:@"userFullInfo"], "a user's full info is the scenario's profile");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"c")[@"total_count"] integerValue], 6, "every user marked as a contact is listed");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"d")[@"id"] longLongValue], 1000002, "a phone number finds its user");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"e")[@"@type"] isEqualToString:@"chat"], "a private chat with a known user is returned");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"y")[@"first_name"] isEqualToString:@"Sam"], "setName changes the account that getMe returns");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(answers, @"j")[@"sessions"] count], 3, "the account lists three sessions");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[TGDemoAnswerTo(after, @"z")[@"sessions"] count], 2, "terminateSession removes the session from the list");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"n")[@"@type"] isEqualToString:@"userPrivacySettingRules"], "the status privacy rule is the scenario's");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"l")[@"days"] integerValue], 180, "the account self-destruct period starts at 180 days");
	td_json_client_destroy(client);
	return outcome;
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
		@"{\"@type\":\"getFile\",\"file_id\":3000001,\"@extra\":\"g\"}",
		@"{\"@type\":\"downloadFile\",\"file_id\":3000002,\"priority\":1,\"offset\":0,\"limit\":0,\"synchronous\":false,\"@extra\":\"h\"}",
		@"{\"@type\":\"cancelDownloadFile\",\"file_id\":3000002,\"only_if_pending\":false,\"@extra\":\"i\"}",
		@"{\"@type\":\"getFile\",\"file_id\":999,\"@extra\":\"j\"}",
	];
	for (NSString *request in requests)
		td_json_client_send(client, request.UTF8String);
	NSArray *answers = TGDemoDrain(client);
	TGTestExpectTrue(&outcome, TGDemoAllDecode(answers), "every sticker and file answer decodes strictly");
	NSArray *sets = TGDemoAnswerTo(answers, @"a")[@"sets"];
	TGTestExpectEqualInteger(&outcome, (NSInteger)sets.count, 1, "the regular sticker set is installed");
	TGTestExpectTrue(&outcome, [sets.firstObject[@"name"] isEqualToString:@"demo_faces"], "the installed set is demo_faces");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"b")[@"total_count"] integerValue], 0, "no mask sets are installed");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"g")[@"id"] integerValue], 3000001, "a sticker file is found by id");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"g")[@"local"][@"path"] hasPrefix:@"/"], "a sticker file's path is absolute inside the bundle");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"h")[@"local"][@"is_downloading_completed"] boolValue], "a download answers with a completed file");
	TGTestExpectTrue(&outcome, [TGDemoAnswerTo(answers, @"i")[@"@type"] isEqualToString:@"ok"], "cancelDownloadFile answers ok");
	TGTestExpectEqualInteger(&outcome, [TGDemoAnswerTo(answers, @"j")[@"code"] integerValue], 404, "an unknown file answers 404");
	TGTestExpectEqualInteger(&outcome, TGDemoCountOf(answers, @"error"), 1, "only the unknown file answers an error");
	td_json_client_destroy(client);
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
};

const size_t TGDemoScenarioCaseCount = sizeof(TGDemoScenarioCases) / sizeof(TGDemoScenarioCases[0]);
