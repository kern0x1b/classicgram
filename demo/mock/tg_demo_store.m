#import "tg_demo_store.h"

static const long long TGDemoMessageIDStep = 1048576;

static NSMutableDictionary *TGDemoObject(NSString *line) {
	return [NSJSONSerialization JSONObjectWithData:[line dataUsingEncoding:NSUTF8StringEncoding] options:NSJSONReadingMutableContainers error:NULL];
}

static NSMutableDictionary *TGDemoDeepCopy(NSDictionary *object) {
	NSData *json = [NSJSONSerialization dataWithJSONObject:object options:0 error:NULL];
	return [NSJSONSerialization JSONObjectWithData:json options:NSJSONReadingMutableContainers error:NULL];
}

static void TGDemoPlaceFile(NSMutableDictionary *file) {
	NSMutableDictionary *local = file[@"local"];
	NSString *path = [[NSBundle mainBundle].resourcePath stringByAppendingPathComponent:local[@"path"]];
	long long size = [[[NSFileManager defaultManager] attributesOfItemAtPath:path error:NULL][NSFileSize] longLongValue];
	local[@"path"] = path;
	file[@"size"] = @(size);
	file[@"expected_size"] = @(size);
	local[@"downloaded_size"] = @(size);
	local[@"downloaded_prefix_size"] = @(size);
}

static void TGDemoIndexFiles(id node, NSMutableDictionary *files) {
	if ([node isKindOfClass:NSArray.class]) {
		for (id child in node)
			TGDemoIndexFiles(child, files);
	} else if ([node isKindOfClass:NSDictionary.class]) {
		NSMutableDictionary *object = node;
		if ([object[@"@type"] isEqualToString:@"file"]) {
			TGDemoPlaceFile(object);
			files[object[@"id"]] = object;
		}
		for (id child in object.allValues)
			TGDemoIndexFiles(child, files);
	}
}

static NSString *TGDemoListKey(NSDictionary *list) {
	return [NSString stringWithFormat:@"%@/%@", list[@"@type"], list[@"chat_folder_id"]];
}

static NSDictionary *TGDemoPositionInList(NSDictionary *chat, NSString *key) {
	for (NSDictionary *position in chat[@"positions"]) {
		if ([TGDemoListKey(position[@"list"]) isEqualToString:key])
			return position;
	}
	return nil;
}

static long long TGDemoOrder(NSDictionary *position) {
	return [position[@"order"] longLongValue];
}

static NSString *TGDemoMainListKey(void) {
	return TGDemoListKey(@{@"@type": @"chatListMain"});
}

static long long TGDemoDateOrder(NSDictionary *chat) {
	return [chat[@"last_message"][@"date"] longLongValue] * 1000 + 1;
}

static long long TGDemoNextPinnedOrder(NSDictionary *chats, NSString *key) {
	long long top = 9000000000000000;
	for (NSNumber *chatID in chats) {
		NSDictionary *position = TGDemoPositionInList(chats[chatID], key);
		if ([position[@"is_pinned"] boolValue] && TGDemoOrder(position) > top)
			top = TGDemoOrder(position);
	}
	return top + 1;
}

static NSString *TGDemoPlainText(NSDictionary *message) {
	NSDictionary *content = message[@"content"];
	NSString *type = content[@"@type"];
	if ([type isEqualToString:@"messageText"])
		return content[@"text"][@"text"];
	if ([type isEqualToString:@"messagePoll"])
		return content[@"poll"][@"question"][@"text"];
	return content[@"caption"][@"text"] ?: @"";
}

static NSArray<NSDictionary *> *TGDemoPage(NSArray<NSDictionary *> *list, long long messageID, long long offset, NSInteger limit) {
	NSInteger count = (NSInteger)list.count;
	NSInteger pivot = count;
	if (messageID != 0) {
		pivot = 0;
		while (pivot < count && [list[pivot][@"id"] longLongValue] <= messageID)
			pivot++;
	}
	NSInteger start = pivot - 1 - (NSInteger)offset;
	if (start >= count)
		start = count - 1;
	NSMutableArray<NSDictionary *> *result = [NSMutableArray array];
	for (NSInteger index = start; index >= 0 && (NSInteger)result.count < limit; index--)
		[result addObject:list[index]];
	return result;
}

@interface TGDemoStore ()
- (NSMutableArray<NSNumber *> *)announcedIDsForKey:(NSString *)key;
- (NSArray<NSDictionary *> *)savedTopicMessages:(NSNumber *)topicID;
- (NSArray<NSNumber *> *)chatIDsInListKey:(NSString *)key;
- (NSMutableArray<NSDictionary *> *)messagesInChat:(NSNumber *)chatID;
- (void)moveChatToTop:(NSNumber *)chatID;
- (NSMutableDictionary *)loadObject:(NSString *)line;
- (NSMutableDictionary *)appendMessageCopyOf:(NSDictionary *)source toChat:(NSNumber *)chatID date:(NSInteger)date;
- (NSDictionary *)originOfMessage:(NSDictionary *)message;
@end

@implementation TGDemoStore {
	NSMutableDictionary *_users;
	NSMutableDictionary *_chats;
	NSMutableDictionary *_messages;
	NSMutableDictionary *_options;
	NSMutableDictionary *_scopes;
	NSMutableDictionary *_announced;
	NSMutableDictionary *_files;
	NSMutableDictionary *_fullInfos;
	NSMutableDictionary *_privacyRules;
	NSMutableDictionary *_account;
	NSMutableDictionary *_basicGroups;
	NSMutableDictionary *_supergroups;
	NSMutableDictionary *_basicGroupInfos;
	NSMutableDictionary *_supergroupInfos;
	NSMutableArray *_sessions;
	NSMutableArray *_stickerSets;
	NSMutableArray *_updates;
	NSMutableArray *_typing;
	NSMutableArray *_savedTopics;
	NSDictionary *_folder;
	NSDictionary *_reactions;
	NSDictionary *_autosave;
	NSDictionary *_storage;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_users = [NSMutableDictionary dictionary];
		_chats = [NSMutableDictionary dictionary];
		_messages = [NSMutableDictionary dictionary];
		_options = [NSMutableDictionary dictionary];
		_scopes = [NSMutableDictionary dictionary];
		_announced = [NSMutableDictionary dictionary];
		_files = [NSMutableDictionary dictionary];
		_fullInfos = [NSMutableDictionary dictionary];
		_privacyRules = [NSMutableDictionary dictionary];
		_account = [NSMutableDictionary dictionary];
		_basicGroups = [NSMutableDictionary dictionary];
		_supergroups = [NSMutableDictionary dictionary];
		_basicGroupInfos = [NSMutableDictionary dictionary];
		_supergroupInfos = [NSMutableDictionary dictionary];
		_sessions = [NSMutableArray array];
		_stickerSets = [NSMutableArray array];
		_updates = [NSMutableArray array];
		_typing = [NSMutableArray array];
		_savedTopics = [NSMutableArray array];
		for (NSString *line in TGDemoScenarioLines(@"users")) {
			NSDictionary *user = [self loadObject:line];
			_users[user[@"id"]] = user;
		}
		for (NSString *line in TGDemoScenarioLines(@"chats")) {
			NSMutableDictionary *chat = [self loadObject:line];
			_chats[chat[@"id"]] = chat;
		}
		for (NSString *line in TGDemoScenarioLines(@"messages")) {
			NSMutableDictionary *message = [self loadObject:line];
			[[self messagesInChat:message[@"chat_id"]] addObject:message];
		}
		for (NSNumber *chatID in _messages) {
			NSMutableArray *list = _messages[chatID];
			[list sortUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
				return [first[@"id"] compare:second[@"id"]];
			}];
			_chats[chatID][@"last_message"] = list.lastObject;
		}
		for (NSString *line in TGDemoScenarioLines(@"groups")) {
			NSDictionary *update = [self loadObject:line];
			NSString *type = update[@"@type"];
			if ([type isEqualToString:@"updateBasicGroup"]) {
				_basicGroups[update[@"basic_group"][@"id"]] = update[@"basic_group"];
			} else if ([type isEqualToString:@"updateSupergroup"]) {
				_supergroups[update[@"supergroup"][@"id"]] = update[@"supergroup"];
			} else if ([type isEqualToString:@"updateBasicGroupFullInfo"]) {
				_basicGroupInfos[update[@"basic_group_id"]] = update[@"basic_group_full_info"];
			} else if ([type isEqualToString:@"updateSupergroupFullInfo"]) {
				_supergroupInfos[update[@"supergroup_id"]] = update[@"supergroup_full_info"];
			}
		}
		for (NSString *line in TGDemoScenarioLines(@"folders")) {
			NSDictionary *object = [self loadObject:line];
			if ([object[@"@type"] isEqualToString:@"chatFolder"]) {
				_folder = object;
			} else {
				[_updates addObject:object];
			}
		}
		for (NSString *line in TGDemoScenarioLines(@"reactions")) {
			_reactions = [self loadObject:line];
		}
		for (NSString *line in TGDemoScenarioLines(@"typing")) {
			[_typing addObject:[self loadObject:line]];
		}
		for (NSString *line in TGDemoScenarioLines(@"saved_topics")) {
			[_savedTopics addObject:[self loadObject:line]];
		}
		for (NSString *line in TGDemoScenarioLines(@"options")) {
			NSDictionary *update = [self loadObject:line];
			[_updates addObject:update];
			_options[update[@"name"]] = update[@"value"];
		}
		for (NSString *line in TGDemoScenarioLines(@"settings")) {
			NSDictionary *object = [self loadObject:line];
			NSString *type = object[@"@type"];
			if ([type isEqualToString:@"updateScopeNotificationSettings"]) {
				_scopes[object[@"scope"][@"@type"]] = object[@"notification_settings"];
			} else if ([type isEqualToString:@"autosaveSettings"]) {
				_autosave = object;
			} else if ([type isEqualToString:@"storageStatistics"]) {
				_storage = object;
			}
		}
		for (NSString *line in TGDemoScenarioLines(@"profile")) {
			NSDictionary *update = [self loadObject:line];
			_fullInfos[update[@"user_id"]] = update[@"user_full_info"];
		}
		for (NSString *line in TGDemoScenarioLines(@"account")) {
			NSDictionary *object = [self loadObject:line];
			NSString *type = object[@"@type"];
			if ([type isEqualToString:@"session"]) {
				[_sessions addObject:object];
			} else if ([type isEqualToString:@"updateUserPrivacySettingRules"]) {
				_privacyRules[object[@"setting"][@"@type"]] = object[@"rules"];
			} else {
				_account[type] = object;
			}
		}
		for (NSString *line in TGDemoScenarioLines(@"stickers")) {
			[_stickerSets addObject:[self loadObject:line]];
		}
	}
	return self;
}

- (NSMutableDictionary *)loadObject:(NSString *)line {
	NSMutableDictionary *object = TGDemoObject(line);
	TGDemoIndexFiles(object, _files);
	return object;
}

- (NSArray<NSDictionary *> *)optionUpdates {
	return _updates;
}

- (NSDictionary *)autosaveSettings {
	return _autosave;
}

- (NSDictionary *)storageStatistics {
	return _storage;
}

- (NSArray<NSDictionary *> *)sessions {
	return _sessions;
}

- (NSDictionary *)chatFolder {
	return _folder;
}

- (NSDictionary *)availableReactions {
	return _reactions;
}

- (NSNumber *)accountID {
	return @([_options[@"my_id"][@"value"] longLongValue]);
}

- (NSDictionary *)userWithID:(NSNumber *)userID {
	return _users[userID];
}

- (NSDictionary *)userWithPhoneNumber:(NSString *)phoneNumber {
	NSCharacterSet *separators = [[NSCharacterSet decimalDigitCharacterSet] invertedSet];
	NSString *digits = [[phoneNumber componentsSeparatedByCharactersInSet:separators] componentsJoinedByString:@""];
	for (NSDictionary *user in _users.allValues) {
		if ([user[@"phone_number"] isEqualToString:digits])
			return user;
	}
	return nil;
}

- (NSArray<NSNumber *> *)contactIDs {
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (NSDictionary *user in _users.allValues) {
		if ([user[@"is_contact"] boolValue])
			[ids addObject:user[@"id"]];
	}
	return [ids sortedArrayUsingSelector:@selector(compare:)];
}

- (NSDictionary *)fullInfoOfUser:(NSNumber *)userID {
	return _fullInfos[userID];
}

- (NSDictionary *)chatWithID:(NSNumber *)chatID {
	return _chats[chatID];
}

- (NSDictionary *)privateChatWithUserID:(NSNumber *)userID {
	for (NSDictionary *chat in _chats.allValues) {
		NSDictionary *type = chat[@"type"];
		if ([type[@"@type"] isEqualToString:@"chatTypePrivate"] && [type[@"user_id"] isEqualToNumber:userID])
			return chat;
	}
	return nil;
}

- (NSDictionary *)basicGroupWithID:(NSNumber *)groupID {
	return _basicGroups[groupID];
}

- (NSDictionary *)basicGroupFullInfoWithID:(NSNumber *)groupID {
	return _basicGroupInfos[groupID];
}

- (NSDictionary *)supergroupWithID:(NSNumber *)groupID {
	return _supergroups[groupID];
}

- (NSDictionary *)supergroupFullInfoWithID:(NSNumber *)groupID {
	return _supergroupInfos[groupID];
}

- (NSNumber *)chatIDOfSupergroup:(NSNumber *)supergroupID {
	return @(-1000000000000LL - [supergroupID longLongValue]);
}

- (NSArray<NSDictionary *> *)membersOfChat:(NSNumber *)chatID {
	NSMutableArray<NSDictionary *> *members = [NSMutableArray array];
	NSString *name = [NSString stringWithFormat:@"group_%lld", llabs([chatID longLongValue])];
	for (NSString *line in TGDemoScenarioLines(name))
		[members addObject:TGDemoObject(line)];
	return members;
}

- (NSDictionary *)memberOfChat:(NSNumber *)chatID userID:(NSNumber *)userID {
	for (NSDictionary *member in [self membersOfChat:chatID]) {
		if ([member[@"member_id"][@"user_id"] isEqualToNumber:userID])
			return member;
	}
	return nil;
}

- (NSArray<NSDictionary *> *)groupUpdatesOfChat:(NSDictionary *)chat {
	NSDictionary *type = chat[@"type"];
	if ([type[@"@type"] isEqualToString:@"chatTypeBasicGroup"]) {
		NSDictionary *group = _basicGroups[type[@"basic_group_id"]];
		return group ? @[@{@"@type": @"updateBasicGroup", @"basic_group": group}] : @[];
	}
	if ([type[@"@type"] isEqualToString:@"chatTypeSupergroup"]) {
		NSDictionary *group = _supergroups[type[@"supergroup_id"]];
		return group ? @[@{@"@type": @"updateSupergroup", @"supergroup": group}] : @[];
	}
	return @[];
}

- (NSArray<NSDictionary *> *)typingUpdatesForChat:(NSNumber *)chatID {
	NSMutableArray<NSDictionary *> *updates = [NSMutableArray array];
	for (NSDictionary *update in _typing) {
		if ([update[@"chat_id"] isEqualToNumber:chatID])
			[updates addObject:update];
	}
	return updates;
}

- (NSDictionary *)optionNamed:(NSString *)name {
	return _options[name];
}

- (void)setOption:(NSDictionary *)value named:(NSString *)name {
	_options[name] = value;
}

- (NSDictionary *)scopeSettingsForScope:(NSDictionary *)scope {
	return _scopes[scope[@"@type"]];
}

- (NSDictionary *)fileWithID:(NSNumber *)fileID {
	return _files[fileID];
}

- (NSArray<NSDictionary *> *)stickerSetsOfType:(NSString *)type {
	NSMutableArray<NSDictionary *> *sets = [NSMutableArray array];
	for (NSDictionary *set in _stickerSets) {
		if ([set[@"sticker_type"][@"@type"] isEqualToString:type])
			[sets addObject:set];
	}
	return sets;
}

- (NSDictionary *)accountObjectOfType:(NSString *)type {
	return _account[type];
}

- (void)setAccountObject:(NSDictionary *)object {
	_account[object[@"@type"]] = object;
}

- (NSDictionary *)privacyRulesForSetting:(NSDictionary *)setting {
	return _privacyRules[setting[@"@type"]];
}

- (void)setPrivacyRules:(NSDictionary *)rules forSetting:(NSDictionary *)setting {
	_privacyRules[setting[@"@type"]] = rules;
}

- (void)terminateSessionWithID:(NSString *)sessionID {
	for (NSDictionary *object in [_sessions copy]) {
		if ([object[@"id"] isEqualToString:sessionID])
			[_sessions removeObject:object];
	}
}

- (NSDictionary *)renameAccountFirstName:(NSString *)firstName lastName:(NSString *)lastName {
	NSMutableDictionary *me = _users[self.accountID];
	me[@"first_name"] = firstName;
	me[@"last_name"] = lastName;
	return me;
}

- (NSDictionary *)setAccountUsername:(NSString *)username {
	NSMutableDictionary *me = _users[self.accountID];
	NSMutableDictionary *usernames = me[@"usernames"];
	usernames[@"active_usernames"] = username.length > 0 ? @[username] : @[];
	return me;
}

- (NSDictionary *)setAccountBio:(NSString *)bio {
	NSMutableDictionary *info = _fullInfos[self.accountID];
	info[@"bio"] = @{@"@type": @"formattedText", @"text": bio, @"entities": @[]};
	return info;
}

- (NSMutableArray<NSNumber *> *)announcedIDsForKey:(NSString *)key {
	NSMutableArray<NSNumber *> *announced = _announced[key];
	if (!announced) {
		announced = [NSMutableArray array];
		_announced[key] = announced;
	}
	return announced;
}

- (NSArray<NSNumber *> *)chatIDsInListKey:(NSString *)key {
	NSMutableDictionary *chats = _chats;
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (NSNumber *chatID in chats) {
		if (TGDemoPositionInList(chats[chatID], key))
			[ids addObject:chatID];
	}
	return [ids sortedArrayUsingComparator:^NSComparisonResult(NSNumber *first, NSNumber *second) {
		long long firstOrder = TGDemoOrder(TGDemoPositionInList(chats[first], key));
		long long secondOrder = TGDemoOrder(TGDemoPositionInList(chats[second], key));
		if (firstOrder != secondOrder)
			return firstOrder > secondOrder ? NSOrderedAscending : NSOrderedDescending;
		return [first compare:second];
	}];
}

- (NSArray<NSDictionary *> *)announceChatsInList:(NSDictionary *)list limit:(NSInteger)limit {
	NSString *key = TGDemoListKey(list);
	NSMutableArray<NSNumber *> *announced = [self announcedIDsForKey:key];
	NSMutableArray<NSDictionary *> *updates = [NSMutableArray array];
	NSInteger count = 0;
	for (NSNumber *chatID in [self chatIDsInListKey:key]) {
		if (count == limit)
			break;
		if ([announced containsObject:chatID])
			continue;
		NSDictionary *chat = _chats[chatID];
		[updates addObjectsFromArray:[self groupUpdatesOfChat:chat]];
		[updates addObject:@{@"@type": @"updateNewChat", @"chat": chat}];
		for (NSDictionary *position in chat[@"positions"])
			[updates addObject:@{@"@type": @"updateChatPosition", @"chat_id": chatID, @"position": position}];
		[announced addObject:chatID];
		count++;
	}
	return updates;
}

- (NSArray<NSNumber *> *)announcedChatIDsInList:(NSDictionary *)list limit:(NSInteger)limit {
	NSString *key = TGDemoListKey(list);
	NSArray<NSNumber *> *announced = [self announcedIDsForKey:key];
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (NSNumber *chatID in [self chatIDsInListKey:key]) {
		if ((NSInteger)ids.count == limit)
			break;
		if ([announced containsObject:chatID])
			[ids addObject:chatID];
	}
	return ids;
}

- (NSArray<NSDictionary *> *)positionsOfChat:(NSNumber *)chatID {
	return _chats[chatID][@"positions"];
}

- (NSMutableArray<NSDictionary *> *)messagesInChat:(NSNumber *)chatID {
	NSMutableArray *list = _messages[chatID];
	if (!list) {
		list = [NSMutableArray array];
		_messages[chatID] = list;
	}
	return list;
}

- (NSUInteger)messageCountInChat:(NSNumber *)chatID {
	return [self messagesInChat:chatID].count;
}

- (NSDictionary *)messageWithID:(NSNumber *)messageID inChat:(NSNumber *)chatID {
	for (NSDictionary *message in [self messagesInChat:chatID]) {
		if ([message[@"id"] isEqualToNumber:messageID])
			return message;
	}
	return nil;
}

- (NSArray<NSDictionary *> *)historyInChat:(NSNumber *)chatID fromMessageID:(long long)messageID offset:(long long)offset limit:(NSInteger)limit {
	return TGDemoPage([self messagesInChat:chatID], messageID, offset, limit);
}

- (NSArray<NSDictionary *> *)historyInSavedTopic:(NSNumber *)topicID fromMessageID:(long long)messageID offset:(long long)offset limit:(NSInteger)limit {
	return TGDemoPage([self savedTopicMessages:topicID], messageID, offset, limit);
}

- (NSUInteger)messageCountInSavedTopic:(NSNumber *)topicID {
	return [self savedTopicMessages:topicID].count;
}

- (NSArray<NSDictionary *> *)savedTopicMessages:(NSNumber *)topicID {
	NSMutableArray<NSDictionary *> *list = [NSMutableArray array];
	for (NSDictionary *message in [self messagesInChat:[self accountID]]) {
		if ([message[@"topic_id"][@"saved_messages_topic_id"] isEqualToNumber:topicID])
			[list addObject:message];
	}
	return list;
}

- (NSArray<NSDictionary *> *)announceSavedTopicsWithLimit:(NSInteger)limit {
	NSMutableArray<NSNumber *> *announced = [self announcedIDsForKey:@"saved-topics"];
	NSMutableArray<NSDictionary *> *updates = [NSMutableArray array];
	for (NSDictionary *topic in _savedTopics) {
		if ((NSInteger)updates.count == limit)
			break;
		if ([announced containsObject:topic[@"id"]])
			continue;
		[updates addObject:@{@"@type": @"updateSavedMessagesTopic", @"topic": topic}];
		[announced addObject:topic[@"id"]];
	}
	if (updates.count > 0)
		[updates insertObject:@{@"@type": @"updateSavedMessagesTopicCount", @"topic_count": @(_savedTopics.count)} atIndex:0];
	return updates;
}

- (NSDictionary *)pinnedMessageInChat:(NSNumber *)chatID {
	NSArray<NSDictionary *> *list = [self messagesInChat:chatID];
	for (NSInteger index = (NSInteger)list.count - 1; index >= 0; index--) {
		if ([list[index][@"is_pinned"] boolValue])
			return list[index];
	}
	return nil;
}

- (NSArray<NSDictionary *> *)searchMessagesInChat:(NSNumber *)chatID query:(NSString *)query pinnedOnly:(BOOL)pinnedOnly fromMessageID:(long long)messageID {
	NSArray<NSDictionary *> *list = [self messagesInChat:chatID];
	NSMutableArray<NSDictionary *> *found = [NSMutableArray array];
	for (NSInteger index = (NSInteger)list.count - 1; index >= 0; index--) {
		NSDictionary *message = list[index];
		if (messageID != 0 && [message[@"id"] longLongValue] >= messageID)
			continue;
		if (pinnedOnly && ![message[@"is_pinned"] boolValue])
			continue;
		if (query.length > 0 && [TGDemoPlainText(message) rangeOfString:query options:NSCaseInsensitiveSearch].location == NSNotFound)
			continue;
		[found addObject:message];
	}
	return found;
}

- (NSArray<NSDictionary *> *)searchMessagesWithQuery:(NSString *)query {
	NSMutableArray<NSDictionary *> *found = [NSMutableArray array];
	if (query.length == 0)
		return found;
	for (NSNumber *chatID in _messages) {
		for (NSDictionary *message in _messages[chatID]) {
			if ([TGDemoPlainText(message) rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound)
				[found addObject:message];
		}
	}
	return [found sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
		return [second[@"date"] compare:first[@"date"]];
	}];
}

- (NSDictionary *)messageNearDate:(NSInteger)date inChat:(NSNumber *)chatID {
	NSArray<NSDictionary *> *list = [self messagesInChat:chatID];
	NSDictionary *found = list.firstObject;
	for (NSDictionary *message in list) {
		if ([message[@"date"] integerValue] <= date)
			found = message;
	}
	return found;
}

- (void)moveChatToTop:(NSNumber *)chatID {
	NSString *key = TGDemoMainListKey();
	long long top = 0;
	for (NSNumber *other in _chats) {
		NSDictionary *position = TGDemoPositionInList(_chats[other], key);
		if (position && TGDemoOrder(position) > top)
			top = TGDemoOrder(position);
	}
	NSMutableDictionary *chat = _chats[chatID];
	NSMutableArray *positions = [NSMutableArray array];
	for (NSDictionary *position in chat[@"positions"]) {
		if ([TGDemoListKey(position[@"list"]) isEqualToString:key]) {
			NSMutableDictionary *moved = [position mutableCopy];
			moved[@"order"] = [NSString stringWithFormat:@"%lld", top + 1];
			[positions addObject:moved];
		} else {
			[positions addObject:position];
		}
	}
	chat[@"positions"] = positions;
}

- (NSDictionary *)originOfMessage:(NSDictionary *)message {
	if ([message[@"sender_id"][@"@type"] isEqualToString:@"messageSenderUser"])
		return @{@"@type": @"messageOriginUser", @"sender_user_id": message[@"sender_id"][@"user_id"]};
	return @{@"@type": @"messageOriginChannel", @"chat_id": message[@"chat_id"], @"message_id": message[@"id"], @"author_signature": @""};
}

- (NSMutableDictionary *)appendMessageCopyOf:(NSDictionary *)source toChat:(NSNumber *)chatID date:(NSInteger)date {
	NSMutableArray<NSDictionary *> *list = [self messagesInChat:chatID];
	NSMutableDictionary *message = TGDemoDeepCopy(source);
	message[@"id"] = @([list.lastObject[@"id"] longLongValue] + TGDemoMessageIDStep);
	[message removeObjectsForKeys:@[@"reply_to", @"forward_info", @"interaction_info", @"reply_markup", @"sending_state", @"scheduling_state"]];
	message[@"chat_id"] = chatID;
	message[@"date"] = @(date);
	message[@"sender_id"] = @{@"@type": @"messageSenderUser", @"user_id": self.accountID};
	message[@"is_outgoing"] = @YES;
	message[@"is_pinned"] = @NO;
	[list addObject:message];
	_chats[chatID][@"last_message"] = message;
	[self moveChatToTop:chatID];
	return message;
}

- (NSDictionary *)appendTextMessage:(NSString *)text toChat:(NSNumber *)chatID date:(NSInteger)date {
	NSDictionary *template = [self messagesInChat:chatID].lastObject;
	if (!template)
		return nil;
	NSMutableDictionary *message = [self appendMessageCopyOf:template toChat:chatID date:date];
	message[@"content"] = @{@"@type": @"messageText", @"text": @{@"@type": @"formattedText", @"text": text, @"entities": @[]}};
	return message;
}

- (NSArray<NSMutableDictionary *> *)forwardMessages:(NSArray<NSNumber *> *)messageIDs fromChat:(NSNumber *)fromChatID toChat:(NSNumber *)chatID date:(NSInteger)date {
	NSMutableArray<NSMutableDictionary *> *copies = [NSMutableArray array];
	for (NSNumber *messageID in messageIDs) {
		NSDictionary *source = [self messageWithID:messageID inChat:fromChatID];
		if (!source)
			continue;
		NSMutableDictionary *copy = [self appendMessageCopyOf:source toChat:chatID date:date];
		copy[@"forward_info"] = @{@"@type": @"messageForwardInfo", @"origin": [self originOfMessage:source], @"date": source[@"date"], @"public_service_announcement_type": @""};
		[copies addObject:copy];
	}
	return copies;
}

- (NSArray<NSDictionary *> *)deleteMessages:(NSArray<NSNumber *> *)messageIDs inChat:(NSNumber *)chatID {
	NSMutableArray<NSDictionary *> *list = [self messagesInChat:chatID];
	NSMutableArray<NSNumber *> *removed = [NSMutableArray array];
	for (NSDictionary *message in [list copy]) {
		if ([messageIDs containsObject:message[@"id"]]) {
			[removed addObject:message[@"id"]];
			[list removeObject:message];
		}
	}
	if (removed.count == 0)
		return @[];
	NSMutableDictionary *chat = _chats[chatID];
	id last = list.lastObject ?: [NSNull null];
	chat[@"last_message"] = last;
	return @[
		@{@"@type": @"updateDeleteMessages", @"chat_id": chatID, @"message_ids": removed, @"is_permanent": @YES, @"from_cache": @NO},
		@{@"@type": @"updateChatLastMessage", @"chat_id": chatID, @"last_message": last, @"positions": chat[@"positions"]},
	];
}

- (NSArray<NSDictionary *> *)editMessage:(NSNumber *)messageID inChat:(NSNumber *)chatID text:(NSString *)text date:(NSInteger)date {
	NSMutableDictionary *message = (NSMutableDictionary *)[self messageWithID:messageID inChat:chatID];
	if (![message[@"is_outgoing"] boolValue] || ![message[@"content"][@"@type"] isEqualToString:@"messageText"])
		return nil;
	message[@"content"] = @{@"@type": @"messageText", @"text": @{@"@type": @"formattedText", @"text": text, @"entities": @[]}};
	message[@"edit_date"] = @(date);
	return @[
		@{@"@type": @"updateMessageContent", @"chat_id": chatID, @"message_id": messageID, @"new_content": message[@"content"]},
		@{@"@type": @"updateMessageEdited", @"chat_id": chatID, @"message_id": messageID, @"edit_date": @(date)},
	];
}

- (NSArray<NSDictionary *> *)addReaction:(NSDictionary *)type toMessage:(NSNumber *)messageID inChat:(NSNumber *)chatID {
	NSMutableDictionary *message = (NSMutableDictionary *)[self messageWithID:messageID inChat:chatID];
	if (!message)
		return nil;
	NSMutableDictionary *info = message[@"interaction_info"];
	if (!info) {
		info = [@{@"@type": @"messageInteractionInfo", @"view_count": @0, @"forward_count": @0} mutableCopy];
		info[@"reactions"] = [@{@"@type": @"messageReactions", @"reactions": [NSMutableArray array], @"are_tags": @NO, @"paid_reactors": [NSMutableArray array], @"can_get_added_reactions": @NO} mutableCopy];
		message[@"interaction_info"] = info;
	}
	NSMutableDictionary *reactions = info[@"reactions"];
	NSMutableArray *list = reactions[@"reactions"];
	NSMutableDictionary *existing = nil;
	for (NSMutableDictionary *item in list) {
		if ([item[@"type"][@"emoji"] isEqualToString:type[@"emoji"]])
			existing = item;
	}
	if (existing) {
		if ([existing[@"is_chosen"] boolValue])
			return @[];
		existing[@"total_count"] = @([existing[@"total_count"] integerValue] + 1);
		existing[@"is_chosen"] = @YES;
	} else {
		[list addObject:[@{@"@type": @"messageReaction", @"type": type, @"total_count": @1, @"is_chosen": @YES, @"recent_sender_ids": @[]} mutableCopy]];
	}
	return @[@{@"@type": @"updateMessageInteractionInfo", @"chat_id": chatID, @"message_id": messageID, @"interaction_info": info}];
}

- (NSArray<NSDictionary *> *)answerPollWithOptions:(NSArray<NSNumber *> *)options message:(NSNumber *)messageID inChat:(NSNumber *)chatID {
	NSMutableDictionary *message = (NSMutableDictionary *)[self messageWithID:messageID inChat:chatID];
	NSMutableDictionary *content = message[@"content"];
	if (![content[@"@type"] isEqualToString:@"messagePoll"])
		return nil;
	NSMutableArray *list = content[@"poll"][@"options"];
	long long total = 0;
	for (NSUInteger index = 0; index < list.count; index++) {
		NSMutableDictionary *option = list[index];
		BOOL chosen = [options containsObject:@((NSInteger)index)];
		NSInteger votes = [option[@"voter_count"] integerValue];
		if (chosen && ![option[@"is_chosen"] boolValue])
			votes++;
		if (!chosen && [option[@"is_chosen"] boolValue])
			votes--;
		option[@"voter_count"] = @(votes);
		option[@"is_chosen"] = @(chosen);
		total += votes;
	}
	for (NSMutableDictionary *option in list)
		option[@"vote_percentage"] = @(total > 0 ? [option[@"voter_count"] longLongValue] * 100 / total : 0);
	content[@"poll"][@"total_voter_count"] = @(total);
	return @[@{@"@type": @"updateMessageContent", @"chat_id": chatID, @"message_id": messageID, @"new_content": content}];
}

- (NSArray<NSDictionary *> *)setPinned:(BOOL)pinned message:(NSNumber *)messageID inChat:(NSNumber *)chatID {
	NSMutableDictionary *message = (NSMutableDictionary *)[self messageWithID:messageID inChat:chatID];
	if (!message)
		return nil;
	message[@"is_pinned"] = @(pinned);
	return @[@{@"@type": @"updateMessageIsPinned", @"chat_id": chatID, @"message_id": messageID, @"is_pinned": @(pinned)}];
}

- (NSArray<NSDictionary *> *)unpinAllInChat:(NSNumber *)chatID {
	NSMutableArray<NSDictionary *> *updates = [NSMutableArray array];
	for (NSMutableDictionary *message in [self messagesInChat:chatID]) {
		if ([message[@"is_pinned"] boolValue]) {
			message[@"is_pinned"] = @NO;
			[updates addObject:@{@"@type": @"updateMessageIsPinned", @"chat_id": chatID, @"message_id": message[@"id"], @"is_pinned": @NO}];
		}
	}
	return updates;
}

- (NSDictionary *)activeStoriesOfChat:(NSNumber *)chatID {
	return @{@"@type": @"chatActiveStories", @"chat_id": chatID, @"list": @{@"@type": @"storyListMain"}, @"order": @0, @"can_be_archived": @NO, @"max_read_story_id": @0, @"stories": @[]};
}

- (NSDictionary *)markChatReadInbox:(NSNumber *)chatID {
	NSMutableDictionary *chat = _chats[chatID];
	NSDictionary *last = [self messagesInChat:chatID].lastObject;
	chat[@"unread_count"] = @0;
	chat[@"last_read_inbox_message_id"] = last[@"id"];
	return @{@"@type": @"updateChatReadInbox", @"chat_id": chatID, @"last_read_inbox_message_id": last[@"id"], @"unread_count": @0};
}

- (NSDictionary *)setMarkedAsUnread:(BOOL)marked inChat:(NSNumber *)chatID {
	NSMutableDictionary *chat = _chats[chatID];
	chat[@"is_marked_as_unread"] = @(marked);
	return @{@"@type": @"updateChatIsMarkedAsUnread", @"chat_id": chatID, @"is_marked_as_unread": @(marked)};
}

- (NSDictionary *)setChatPinned:(BOOL)pinned inList:(NSDictionary *)list chat:(NSNumber *)chatID {
	NSString *key = TGDemoListKey(list);
	NSMutableDictionary *chat = _chats[chatID];
	NSDictionary *current = TGDemoPositionInList(chat, key);
	if (!current)
		return nil;
	NSDictionary *updated = current;
	if ([current[@"is_pinned"] boolValue] != pinned) {
		NSMutableDictionary *moved = [current mutableCopy];
		moved[@"is_pinned"] = @(pinned);
		moved[@"order"] = [NSString stringWithFormat:@"%lld", pinned ? TGDemoNextPinnedOrder(_chats, key) : TGDemoDateOrder(chat)];
		updated = moved;
	}
	NSMutableArray *positions = [NSMutableArray array];
	for (NSDictionary *position in chat[@"positions"])
		[positions addObject:[TGDemoListKey(position[@"list"]) isEqualToString:key] ? updated : position];
	chat[@"positions"] = positions;
	return @{@"@type": @"updateChatPosition", @"chat_id": chatID, @"position": updated};
}

- (NSArray<NSDictionary *> *)moveChat:(NSNumber *)chatID toList:(NSDictionary *)list {
	NSString *key = TGDemoListKey(list);
	NSMutableDictionary *chat = _chats[chatID];
	if (TGDemoPositionInList(chat, key))
		return @[];
	NSString *leaving = nil;
	if ([list[@"@type"] isEqualToString:@"chatListArchive"])
		leaving = TGDemoMainListKey();
	else if ([list[@"@type"] isEqualToString:@"chatListMain"])
		leaving = TGDemoListKey(@{@"@type": @"chatListArchive"});
	NSMutableArray *positions = [NSMutableArray array];
	NSMutableArray *updates = [NSMutableArray array];
	for (NSDictionary *position in chat[@"positions"]) {
		if (leaving && [TGDemoListKey(position[@"list"]) isEqualToString:leaving]) {
			NSMutableDictionary *gone = [position mutableCopy];
			gone[@"order"] = @"0";
			gone[@"is_pinned"] = @NO;
			[updates addObject:@{@"@type": @"updateChatPosition", @"chat_id": chatID, @"position": gone}];
		} else {
			[positions addObject:position];
		}
	}
	NSDictionary *added = @{@"@type": @"chatPosition", @"list": list, @"order": [NSString stringWithFormat:@"%lld", TGDemoDateOrder(chat)], @"is_pinned": @NO};
	[positions addObject:added];
	[updates addObject:@{@"@type": @"updateChatPosition", @"chat_id": chatID, @"position": added}];
	chat[@"positions"] = positions;
	return updates;
}

- (NSArray<NSDictionary *> *)markListRead:(NSDictionary *)list {
	NSString *key = TGDemoListKey(list);
	NSMutableArray *updates = [NSMutableArray array];
	for (NSNumber *chatID in [[_chats allKeys] sortedArrayUsingSelector:@selector(compare:)]) {
		NSMutableDictionary *chat = _chats[chatID];
		if (!TGDemoPositionInList(chat, key))
			continue;
		if ([chat[@"unread_count"] integerValue] > 0 && [self messagesInChat:chatID].count)
			[updates addObject:[self markChatReadInbox:chatID]];
		if ([chat[@"is_marked_as_unread"] boolValue])
			[updates addObject:[self setMarkedAsUnread:NO inChat:chatID]];
	}
	return updates;
}

@end
