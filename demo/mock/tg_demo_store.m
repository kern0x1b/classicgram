#import "tg_demo_store.h"

static const long long TGDemoMessageIDStep = 1048576;

static NSMutableDictionary *TGDemoObject(NSString *line) {
	return [NSJSONSerialization JSONObjectWithData:[line dataUsingEncoding:NSUTF8StringEncoding] options:NSJSONReadingMutableContainers error:NULL];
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

@interface TGDemoStore ()
- (NSMutableArray<NSNumber *> *)announcedIDsForKey:(NSString *)key;
- (NSArray<NSNumber *> *)chatIDsInListKey:(NSString *)key;
- (NSMutableArray<NSDictionary *> *)messagesInChat:(NSNumber *)chatID;
- (void)moveChatToTop:(NSNumber *)chatID;
@end

@implementation TGDemoStore {
	NSMutableDictionary *_users;
	NSMutableDictionary *_chats;
	NSMutableDictionary *_messages;
	NSMutableDictionary *_options;
	NSMutableDictionary *_scopes;
	NSMutableDictionary *_announced;
	NSMutableArray *_updates;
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
		_updates = [NSMutableArray array];
		for (NSString *line in TGDemoScenarioLines(@"users")) {
			NSDictionary *user = TGDemoObject(line);
			_users[user[@"id"]] = user;
		}
		for (NSString *line in TGDemoScenarioLines(@"chats")) {
			NSMutableDictionary *chat = TGDemoObject(line);
			_chats[chat[@"id"]] = chat;
		}
		for (NSString *line in TGDemoScenarioLines(@"messages")) {
			NSMutableDictionary *message = TGDemoObject(line);
			[[self messagesInChat:message[@"chat_id"]] addObject:message];
		}
		for (NSNumber *chatID in _messages) {
			NSMutableArray *list = _messages[chatID];
			[list sortUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
				return [first[@"id"] compare:second[@"id"]];
			}];
			_chats[chatID][@"last_message"] = list.lastObject;
		}
		for (NSString *line in TGDemoScenarioLines(@"options")) {
			NSDictionary *update = TGDemoObject(line);
			[_updates addObject:update];
			_options[update[@"name"]] = update[@"value"];
		}
		for (NSString *line in TGDemoScenarioLines(@"settings")) {
			NSDictionary *object = TGDemoObject(line);
			NSString *type = object[@"@type"];
			if ([type isEqualToString:@"updateScopeNotificationSettings"]) {
				_scopes[object[@"scope"][@"@type"]] = object[@"notification_settings"];
			} else if ([type isEqualToString:@"autosaveSettings"]) {
				_autosave = object;
			} else if ([type isEqualToString:@"storageStatistics"]) {
				_storage = object;
			}
		}
	}
	return self;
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

- (NSNumber *)accountID {
	return @([_options[@"my_id"][@"value"] longLongValue]);
}

- (NSDictionary *)userWithID:(NSNumber *)userID {
	return _users[userID];
}

- (NSDictionary *)chatWithID:(NSNumber *)chatID {
	return _chats[chatID];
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
	NSArray<NSDictionary *> *list = [self messagesInChat:chatID];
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

- (NSDictionary *)appendTextMessage:(NSString *)text toChat:(NSNumber *)chatID date:(NSInteger)date {
	NSMutableArray<NSDictionary *> *list = [self messagesInChat:chatID];
	NSMutableDictionary *message = [list.lastObject mutableCopy];
	if (!message)
		return nil;
	message[@"id"] = @([message[@"id"] longLongValue] + TGDemoMessageIDStep);
	[message removeObjectsForKeys:@[@"reply_to", @"forward_info", @"interaction_info", @"reply_markup", @"sending_state", @"scheduling_state"]];
	message[@"date"] = @(date);
	message[@"sender_id"] = @{@"@type": @"messageSenderUser", @"user_id": self.accountID};
	message[@"is_outgoing"] = @YES;
	message[@"is_pinned"] = @NO;
	message[@"content"] = @{@"@type": @"messageText", @"text": @{@"@type": @"formattedText", @"text": text, @"entities": @[]}};
	[list addObject:message];
	_chats[chatID][@"last_message"] = message;
	[self moveChatToTop:chatID];
	return message;
}

- (NSDictionary *)markChatReadInbox:(NSNumber *)chatID {
	NSMutableDictionary *chat = _chats[chatID];
	NSDictionary *last = [self messagesInChat:chatID].lastObject;
	chat[@"unread_count"] = @0;
	chat[@"last_read_inbox_message_id"] = last[@"id"];
	return @{@"@type": @"updateChatReadInbox", @"chat_id": chatID, @"last_read_inbox_message_id": last[@"id"], @"unread_count": @0};
}

@end
