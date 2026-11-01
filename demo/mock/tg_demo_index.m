#import "tg_demo_index.h"
#import "tg_demo_typed.h"

@interface TGDemoIndex ()
- (void)loadObject:(NSMutableDictionary *)object fromFile:(NSString *)file;
- (void)addWorldObject:(NSMutableDictionary *)object;
- (void)ownedType:(NSString *)type key:(id)key value:(NSMutableDictionary *)value;
- (void)indexNested:(id)node;
- (NSDictionary *)singletonOfType:(NSString *)type;
- (NSDictionary *)tableNamed:(NSString *)table key:(id)key;
- (NSDictionary *)ownedOfType:(NSString *)type key:(id)key member:(NSDictionary *)member;
- (NSArray<NSDictionary *> *)membersOfChat:(id)chatID;
- (NSArray<NSDictionary *> *)chatsInList:(NSDictionary *)list;
- (NSArray<NSDictionary *> *)groupUpdatesOfChat:(NSDictionary *)chat;
- (NSNumber *)chatIDOfSupergroup:(id)supergroupID;
- (NSArray<NSDictionary *> *)baseItemsFor:(NSDictionary *)descriptor request:(NSDictionary *)request;
- (BOOL)item:(NSDictionary *)item matches:(NSDictionary *)descriptor request:(NSDictionary *)request;
- (NSDictionary *)internalLink:(NSDictionary *)request;
@end

static NSString *TGDemoKey(id value) {
	return [NSString stringWithFormat:@"%@", value];
}

static NSMutableDictionary *TGDemoParse(NSString *line) {
	return [NSJSONSerialization JSONObjectWithData:[line dataUsingEncoding:NSUTF8StringEncoding] options:NSJSONReadingMutableContainers error:NULL];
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

static NSString *TGDemoDigits(NSString *text) {
	return [[text componentsSeparatedByCharactersInSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]] componentsJoinedByString:@""];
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

static NSString *TGDemoQueryValue(id value) {
	NSString *text = [NSString stringWithFormat:@"%@", value ?: @""];
	NSMutableString *escaped = [NSMutableString string];
	for (const char *cursor = text.UTF8String; *cursor; cursor++) {
		unsigned char byte = (unsigned char)*cursor;
		BOOL plain = (byte >= '0' && byte <= '9') || (byte >= 'a' && byte <= 'z') || (byte >= 'A' && byte <= 'Z') || byte == '-' || byte == '.' || byte == '_' || byte == '~';
		if (plain)
			[escaped appendFormat:@"%c", byte];
		else
			[escaped appendFormat:@"%%%02X", byte];
	}
	return escaped;
}

static NSArray<NSString *> *TGDemoWorldFiles(void) {
	return @[@"users", @"chats", @"messages", @"groups", @"folders", @"reactions", @"typing", @"saved_topics", @"options", @"settings", @"profile", @"account", @"stickers"];
}

@implementation TGDemoIndex {
	NSMutableDictionary<NSString *, NSMutableDictionary<NSString *, NSMutableDictionary *> *> *_entities;
	NSMutableDictionary<NSString *, NSMutableArray<NSMutableDictionary *> *> *_messages;
	NSMutableDictionary<NSString *, NSMutableArray<NSMutableDictionary *> *> *_worldLists;
	NSMutableDictionary<NSString *, NSMutableDictionary<NSString *, NSMutableDictionary *> *> *_owned;
	NSMutableDictionary<NSString *, NSMutableDictionary *> *_options;
	NSMutableDictionary<NSString *, NSMutableDictionary *> *_scopes;
	NSMutableDictionary<NSString *, NSMutableDictionary *> *_privacy;
	NSMutableArray<NSDictionary *> *_startup;
	NSMutableArray<NSDictionary *> *_typing;
}

+ (instancetype)shared {
	static TGDemoIndex *index;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		index = [[TGDemoIndex alloc] init];
	});
	return index;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_entities = [NSMutableDictionary dictionary];
		for (NSString *type in TGDemoEntityTypeNames())
			_entities[type] = [NSMutableDictionary dictionary];
		_messages = [NSMutableDictionary dictionary];
		_worldLists = [NSMutableDictionary dictionary];
		_owned = [NSMutableDictionary dictionary];
		_options = [NSMutableDictionary dictionary];
		_scopes = [NSMutableDictionary dictionary];
		_privacy = [NSMutableDictionary dictionary];
		_startup = [NSMutableArray array];
		_typing = [NSMutableArray array];
		for (NSString *file in TGDemoWorldFiles()) {
			for (NSString *line in TGDemoScenarioLines(file))
				[self loadObject:TGDemoParse(line) fromFile:file];
		}
		for (NSString *chatKey in _messages) {
			NSMutableArray *list = _messages[chatKey];
			[list sortUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
				return [first[@"id"] compare:second[@"id"]];
			}];
			NSMutableDictionary *chat = _entities[@"chat"][chatKey];
			if (chat)
				chat[@"last_message"] = list.lastObject;
		}
	}
	return self;
}

- (void)loadObject:(NSMutableDictionary *)object fromFile:(NSString *)file {
	NSString *type = object[@"@type"];
	if ([type isEqualToString:@"updateOption"]) {
		[_startup addObject:object];
		_options[object[@"name"]] = object[@"value"];
	} else if ([type isEqualToString:@"updateChatFolders"]) {
		[_startup addObject:object];
	} else if ([type isEqualToString:@"updateScopeNotificationSettings"]) {
		_scopes[object[@"scope"][@"@type"]] = object[@"notification_settings"];
	} else if ([type isEqualToString:@"updateUserPrivacySettingRules"]) {
		_privacy[object[@"setting"][@"@type"]] = object[@"rules"];
	} else if ([type isEqualToString:@"updateUserFullInfo"]) {
		[self ownedType:@"userFullInfo" key:object[@"user_id"] value:object[@"user_full_info"]];
	} else if ([type isEqualToString:@"updateBasicGroupFullInfo"]) {
		[self ownedType:@"basicGroupFullInfo" key:object[@"basic_group_id"] value:object[@"basic_group_full_info"]];
	} else if ([type isEqualToString:@"updateSupergroupFullInfo"]) {
		[self ownedType:@"supergroupFullInfo" key:object[@"supergroup_id"] value:object[@"supergroup_full_info"]];
	} else if ([type isEqualToString:@"updateChatAction"]) {
		[_typing addObject:object];
	} else if (![type hasPrefix:@"update"]) {
		if ([file isEqualToString:@"messages"] && [type isEqualToString:@"message"]) {
			NSString *chatKey = TGDemoKey(object[@"chat_id"]);
			if (!_messages[chatKey])
				_messages[chatKey] = [NSMutableArray array];
			[_messages[chatKey] addObject:object];
		}
		[self addWorldObject:object];
	}
	[self indexNested:object];
}

- (void)addWorldObject:(NSMutableDictionary *)object {
	NSString *type = object[@"@type"];
	if (!type)
		return;
	if (!_worldLists[type])
		_worldLists[type] = [NSMutableArray array];
	[_worldLists[type] addObject:object];
}

- (void)ownedType:(NSString *)type key:(id)key value:(NSMutableDictionary *)value {
	if (!_owned[type])
		_owned[type] = [NSMutableDictionary dictionary];
	_owned[type][TGDemoKey(key)] = value;
}

- (void)indexNested:(id)node {
	if ([node isKindOfClass:NSArray.class]) {
		for (id child in node)
			[self indexNested:child];
		return;
	}
	if (![node isKindOfClass:NSDictionary.class])
		return;
	NSMutableDictionary *object = node;
	NSString *type = object[@"@type"];
	if ([type isEqualToString:@"file"])
		TGDemoPlaceFile(object);
	NSMutableDictionary *table = _entities[type];
	if (table && object[@"id"] && !table[TGDemoKey(object[@"id"])])
		table[TGDemoKey(object[@"id"])] = object;
	for (id child in object.allValues)
		[self indexNested:child];
}

- (NSNumber *)accountID {
	return @([_options[@"my_id"][@"value"] longLongValue]);
}

- (NSDictionary *)entityOfType:(NSString *)type key:(id)key {
	return _entities[type][TGDemoKey(key)];
}

- (NSDictionary *)entityOfType:(NSString *)type field:(NSString *)field value:(id)value {
	NSString *wanted = field.length && [field isEqualToString:@"phone_number"] ? TGDemoDigits(value) : [NSString stringWithFormat:@"%@", value];
	for (NSDictionary *object in _entities[type].allValues) {
		NSString *actual = [field isEqualToString:@"phone_number"] ? TGDemoDigits(object[field]) : TGDemoKey(object[field]);
		if ([actual isEqualToString:wanted])
			return object;
	}
	return nil;
}

- (NSDictionary *)messageWithID:(id)messageID inChat:(id)chatID {
	for (NSDictionary *message in _messages[TGDemoKey(chatID)]) {
		if ([message[@"id"] isEqualToNumber:messageID])
			return message;
	}
	return nil;
}

- (NSDictionary *)privateChatWithUserID:(id)userID {
	for (NSDictionary *chat in _entities[@"chat"].allValues) {
		NSDictionary *type = chat[@"type"];
		if ([type[@"@type"] isEqualToString:@"chatTypePrivate"] && [TGDemoKey(type[@"user_id"]) isEqualToString:TGDemoKey(userID)])
			return chat;
	}
	return nil;
}

- (NSDictionary *)singletonOfType:(NSString *)type {
	return _worldLists[type].firstObject;
}

- (NSDictionary *)tableNamed:(NSString *)table key:(id)key {
	if ([table isEqualToString:@"option"])
		return _options[key];
	if ([table isEqualToString:@"scopeNotificationSettings"])
		return _scopes[key[@"@type"]];
	if ([table isEqualToString:@"privacySetting"])
		return _privacy[key[@"@type"]];
	if ([table isEqualToString:@"chatFolder"])
		return [self singletonOfType:@"chatFolder"];
	return nil;
}

- (NSArray<NSDictionary *> *)membersOfChat:(id)chatID {
	NSString *name = [NSString stringWithFormat:@"group_%lld", llabs([chatID longLongValue])];
	NSMutableArray<NSDictionary *> *members = [NSMutableArray array];
	for (NSString *line in TGDemoScenarioLines(name))
		[members addObject:TGDemoParse(line)];
	return members;
}

- (NSDictionary *)ownedOfType:(NSString *)type key:(id)key member:(NSDictionary *)member {
	if ([type isEqualToString:@"chatMember"]) {
		for (NSDictionary *candidate in [self membersOfChat:key]) {
			if ([TGDemoKey(candidate[@"member_id"][@"user_id"]) isEqualToString:TGDemoKey(member[@"user_id"])])
				return candidate;
		}
		return nil;
	}
	return _owned[type][TGDemoKey(key)];
}

- (NSArray<NSDictionary *> *)chatsInList:(NSDictionary *)list {
	NSString *key = TGDemoListKey(list);
	NSMutableArray<NSDictionary *> *chats = [NSMutableArray array];
	for (NSDictionary *chat in _entities[@"chat"].allValues) {
		if (TGDemoPositionInList(chat, key))
			[chats addObject:chat];
	}
	[chats sortUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
		long long firstOrder = TGDemoOrder(TGDemoPositionInList(first, key));
		long long secondOrder = TGDemoOrder(TGDemoPositionInList(second, key));
		if (firstOrder != secondOrder)
			return firstOrder > secondOrder ? NSOrderedAscending : NSOrderedDescending;
		return [first[@"id"] compare:second[@"id"]];
	}];
	return chats;
}

- (NSArray<NSDictionary *> *)groupUpdatesOfChat:(NSDictionary *)chat {
	NSDictionary *type = chat[@"type"];
	if ([type[@"@type"] isEqualToString:@"chatTypeBasicGroup"]) {
		NSDictionary *group = [self entityOfType:@"basicGroup" key:type[@"basic_group_id"]];
		return group ? @[TGDemoTD_updateBasicGroup(group)] : @[];
	}
	if ([type[@"@type"] isEqualToString:@"chatTypeSupergroup"]) {
		NSDictionary *group = [self entityOfType:@"supergroup" key:type[@"supergroup_id"]];
		return group ? @[TGDemoTD_updateSupergroup(group)] : @[];
	}
	return @[];
}

- (NSArray<NSDictionary *> *)loadPageOf:(NSString *)type request:(NSDictionary *)request announced:(NSMutableDictionary<NSString *, NSNumber *> *)announced {
	NSString *key = [type isEqualToString:@"updateNewChat"] ? [NSString stringWithFormat:@"%@/%@", type, TGDemoListKey(request[@"chat_list"])] : type;
	NSUInteger skip = [announced[key] unsignedIntegerValue];
	NSMutableDictionary *paged = [request mutableCopy];
	paged[@"skip"] = @(skip);
	NSArray<NSDictionary *> *page = [self updatesAfter:type request:paged];
	NSUInteger loaded = 0;
	for (NSDictionary *update in page) {
		if ([update[@"@type"] isEqualToString:type])
			loaded++;
	}
	if (loaded == 0)
		return nil;
	announced[key] = @(skip + loaded);
	return page;
}

- (NSArray<NSDictionary *> *)updatesAfter:(NSString *)type request:(NSDictionary *)request {
	NSMutableArray<NSDictionary *> *updates = [NSMutableArray array];
	if ([type isEqualToString:@"updateOption"] || [type isEqualToString:@"updateChatFolders"]) {
		for (NSDictionary *update in _startup) {
			if ([update[@"@type"] isEqualToString:type])
				[updates addObject:update];
		}
	} else if ([type isEqualToString:@"updateNewChat"]) {
		NSInteger limit = [request[@"limit"] integerValue];
		NSInteger skip = [request[@"skip"] integerValue];
		NSInteger count = 0;
		NSInteger seen = 0;
		for (NSDictionary *chat in [self chatsInList:request[@"chat_list"]]) {
			if (seen++ < skip)
				continue;
			if (count == limit)
				break;
			[updates addObjectsFromArray:[self groupUpdatesOfChat:chat]];
			[updates addObject:TGDemoTD_updateNewChat(chat)];
			for (NSDictionary *position in chat[@"positions"])
				[updates addObject:TGDemoTD_updateChatPosition([chat[@"id"] longLongValue], position)];
			count++;
		}
	} else if ([type isEqualToString:@"updateSavedMessagesTopic"]) {
		NSArray<NSDictionary *> *topics = _worldLists[@"savedMessagesTopic"] ?: @[];
		NSInteger limit = [request[@"limit"] integerValue];
		NSInteger skip = [request[@"skip"] integerValue];
		NSInteger seen = 0;
		for (NSDictionary *topic in topics) {
			if (seen++ < skip)
				continue;
			if ((NSInteger)updates.count == limit)
				break;
			[updates addObject:TGDemoTD_updateSavedMessagesTopic(topic)];
		}
		if (updates.count > 0)
			[updates insertObject:TGDemoTD_updateSavedMessagesTopicCount((int)topics.count) atIndex:0];
	} else if ([type isEqualToString:@"updateChatAction"]) {
		for (NSDictionary *update in _typing) {
			if ([TGDemoKey(update[@"chat_id"]) isEqualToString:TGDemoKey(request[@"chat_id"])])
				[updates addObject:update];
		}
	}
	return updates;
}

- (NSArray<NSDictionary *> *)baseItemsFor:(NSDictionary *)descriptor request:(NSDictionary *)request {
	NSString *base = descriptor[@"base"];
	id scope = descriptor[@"scope"] ? request[descriptor[@"scope"]] : nil;
	if ([base isEqualToString:@"chatMessages"]) {
		return _messages[TGDemoKey(scope)] ?: @[];
	}
	if ([base isEqualToString:@"savedTopicMessages"]) {
		NSMutableArray<NSDictionary *> *list = [NSMutableArray array];
		NSString *topic = TGDemoKey(scope);
		for (NSDictionary *message in _messages[TGDemoKey([self accountID])]) {
			if ([TGDemoKey(message[@"topic_id"][@"saved_messages_topic_id"]) isEqualToString:topic])
				[list addObject:message];
		}
		return list;
	}
	if ([base isEqualToString:@"allMessages"]) {
		NSMutableArray<NSDictionary *> *list = [NSMutableArray array];
		for (NSString *chatKey in _messages)
			[list addObjectsFromArray:_messages[chatKey]];
		return list;
	}
	if ([base isEqualToString:@"chatsInList"]) {
		return [self chatsInList:request[descriptor[@"chatList"]]];
	}
	if ([base isEqualToString:@"entities"]) {
		return [_entities[descriptor[@"type"]].allValues sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
			return [first[@"id"] compare:second[@"id"]];
		}];
	}
	if ([base isEqualToString:@"worldObjects"]) {
		return _worldLists[descriptor[@"type"]] ?: @[];
	}
	if ([base isEqualToString:@"chatMembers"]) {
		return [self membersOfChat:request[descriptor[@"scope"]]];
	}
	if ([base isEqualToString:@"supergroupMembers"]) {
		return [self membersOfChat:[self chatIDOfSupergroup:request[descriptor[@"scope"]]]];
	}
	return @[];
}

- (NSNumber *)chatIDOfSupergroup:(id)supergroupID {
	return @(-1000000000000LL - [supergroupID longLongValue]);
}

- (BOOL)item:(NSDictionary *)item matches:(NSDictionary *)descriptor request:(NSDictionary *)request {
	NSDictionary *where = descriptor[@"where"];
	for (NSString *field in where) {
		if ([item[field] boolValue] != [where[field] boolValue])
			return NO;
	}
	NSString *match = descriptor[@"match"];
	if (match && ![item[match][@"@type"] isEqualToString:request[match][@"@type"]])
		return NO;
	BOOL pinnedFilter = [descriptor[@"pinned"] boolValue] || (descriptor[@"filterField"] && [request[descriptor[@"filterField"]][@"@type"] isEqualToString:@"searchMessagesFilterPinned"]);
	if (pinnedFilter && ![item[@"is_pinned"] boolValue])
		return NO;
	NSString *query = descriptor[@"query"] ? request[descriptor[@"query"]] : nil;
	if (query) {
		if (query.length == 0 && [descriptor[@"base"] isEqualToString:@"allMessages"])
			return NO;
		if (query.length > 0 && [TGDemoPlainText(item) rangeOfString:query options:NSCaseInsensitiveSearch].location == NSNotFound)
			return NO;
	}
	return YES;
}

- (NSDictionary *)answerForList:(NSDictionary *)descriptor request:(NSDictionary *)request {
	if ([descriptor[@"base"] isEqualToString:@"chatMessages"] && !_entities[@"chat"][TGDemoKey(request[descriptor[@"scope"]])])
		return TGDemoTD_error(404, @"Chat not found");
	NSMutableArray<NSDictionary *> *kept = [NSMutableArray array];
	for (NSDictionary *item in [self baseItemsFor:descriptor request:request]) {
		if ([self item:item matches:descriptor request:request])
			[kept addObject:item];
	}
	NSString *sort = descriptor[@"sort"];
	if ([sort isEqualToString:@"id-asc"]) {
		[kept sortUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
			return [first[@"id"] compare:second[@"id"]];
		}];
	} else if ([sort isEqualToString:@"id-desc"]) {
		[kept sortUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
			return [second[@"id"] compare:first[@"id"]];
		}];
	} else if ([sort isEqualToString:@"current-first"]) {
		[kept sortUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
			if ([first[@"is_current"] boolValue] != [second[@"is_current"] boolValue])
				return [first[@"is_current"] boolValue] ? NSOrderedAscending : NSOrderedDescending;
			return [first[@"id"] compare:second[@"id"]];
		}];
	}
	if (descriptor[@"nearest"]) {
		NSInteger date = [request[descriptor[@"nearest"]] integerValue];
		NSDictionary *found = kept.firstObject;
		for (NSDictionary *message in kept) {
			if ([message[@"date"] integerValue] <= date)
				found = message;
		}
		return found ?: TGDemoTD_error(404, [NSString stringWithFormat:@"%@ not found", descriptor[@"notFound"]]);
	}
	if ([descriptor[@"first"] boolValue]) {
		return kept.firstObject ?: TGDemoTD_error(404, [NSString stringWithFormat:@"%@ not found", descriptor[@"notFound"]]);
	}
	NSInteger total = (NSInteger)kept.count;
	NSArray<NSDictionary *> *page = kept;
	NSString *paging = descriptor[@"paging"];
	NSInteger limit = descriptor[@"limit"] ? [request[descriptor[@"limit"]] integerValue] : (NSInteger)kept.count;
	NSString *nextValue = @"";
	if ([paging isEqualToString:@"history"]) {
		long long from = descriptor[@"from"] ? [request[descriptor[@"from"]] longLongValue] : 0;
		long long offset = descriptor[@"offset"] ? [request[descriptor[@"offset"]] longLongValue] : 0;
		NSArray<NSDictionary *> *ascending = [kept sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
			return [first[@"id"] compare:second[@"id"]];
		}];
		page = TGDemoPage(ascending, from, offset, limit);
	} else if ([paging isEqualToString:@"search"]) {
		long long from = descriptor[@"from"] ? [request[descriptor[@"from"]] longLongValue] : 0;
		NSMutableArray<NSDictionary *> *taken = [NSMutableArray array];
		for (NSDictionary *message in kept) {
			if (from != 0 && [message[@"id"] longLongValue] >= from)
				continue;
			if ((NSInteger)taken.count == limit)
				break;
			[taken addObject:message];
		}
		total = (NSInteger)kept.count;
		page = taken;
		if (taken.count < kept.count) {
			NSDictionary *last = taken.lastObject;
			nextValue = [NSString stringWithFormat:@"%@", last[@"id"]];
		}
	} else if ([paging isEqualToString:@"limit"]) {
		page = [kept subarrayWithRange:NSMakeRange(0, MIN((NSUInteger)MAX(limit, 0), kept.count))];
	} else if ([paging isEqualToString:@"slice"]) {
		NSUInteger start = MIN((NSUInteger)[request[descriptor[@"offset"]] integerValue], kept.count);
		NSUInteger length = MIN((NSUInteger)[request[descriptor[@"limit"]] integerValue], kept.count - start);
		page = [kept subarrayWithRange:NSMakeRange(start, length)];
	}
	NSMutableDictionary *wrapper = [NSMutableDictionary dictionaryWithDictionary:descriptor[@"constants"] ?: @{}];
	wrapper[@"@type"] = descriptor[@"wrapper"];
	if (descriptor[@"count"])
		wrapper[descriptor[@"count"]] = @((int)total);
	if (descriptor[@"list"]) {
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *item in page)
			[items addObject:descriptor[@"ids"] ? item[@"id"] : item];
		wrapper[descriptor[@"list"]] = items;
	}
	if (descriptor[@"next"])
		wrapper[descriptor[@"next"]] = [paging isEqualToString:@"search"] ? (nextValue.length ? @([nextValue longLongValue]) : @0) : nextValue;
	return wrapper;
}

- (NSDictionary *)answerEntity:(NSDictionary *)entity what:(NSString *)what {
	return entity ?: TGDemoTD_error(404, [NSString stringWithFormat:@"%@ not found", what]);
}

- (NSDictionary *)answerSingleton:(NSString *)type what:(NSString *)what {
	return [self answerEntity:[self singletonOfType:type] what:what];
}

- (NSDictionary *)answerTable:(NSString *)table key:(id)key what:(NSString *)what {
	NSDictionary *value = [self tableNamed:table key:key];
	if (!value && [table isEqualToString:@"option"])
		return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: option %@ is not mocked", key]);
	return [self answerEntity:value what:what];
}

- (NSDictionary *)answerOwned:(NSString *)type key:(id)key member:(NSDictionary *)member what:(NSString *)what {
	return [self answerEntity:[self ownedOfType:type key:key member:member] what:what];
}

- (NSDictionary *)answerForDerivation:(NSString *)rule request:(NSDictionary *)request {
	if ([rule isEqualToString:@"internal-link"])
		return [self internalLink:request];
	if ([rule isEqualToString:@"user-link"]) {
		NSArray<NSString *> *usernames = [self entityOfType:@"user" key:[self accountID]][@"usernames"][@"active_usernames"];
		if (usernames.count == 0)
			return TGDemoTD_error(404, @"User link not found");
		return TGDemoTD_userLink([NSString stringWithFormat:@"https://t.me/%@", usernames[0]], 0);
	}
	if ([rule isEqualToString:@"administrators"]) {
		NSMutableArray<NSDictionary *> *administrators = [NSMutableArray array];
		for (NSDictionary *member in [self membersOfChat:request[@"chat_id"]]) {
			if ([member[@"status"][@"@type"] isEqualToString:@"chatMemberStatusCreator"])
				[administrators addObject:TGDemoTD_chatAdministrator([member[@"member_id"][@"user_id"] longLongValue], @"", YES, NO)];
		}
		return TGDemoTD_chatAdministrators(administrators);
	}
	if ([rule isEqualToString:@"active-stories"]) {
		return TGDemoTD_chatActiveStories([request[@"chat_id"] longLongValue], TGDemoTD_storyListMain(), 0, NO, 0, @[]);
	}
	return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: derivation %@ is not mocked", rule]);
}

- (NSDictionary *)internalLink:(NSDictionary *)request {
	NSDictionary *type = request[@"type"];
	NSString *kind = type[@"@type"];
	BOOL isHTTP = [request[@"is_http"] boolValue];
	if ([kind isEqualToString:@"internalLinkTypePublicChat"]) {
		NSString *name = TGDemoQueryValue(type[@"chat_username"]);
		NSString *url = isHTTP ? [NSString stringWithFormat:@"https://t.me/%@", name] : [NSString stringWithFormat:@"tg://resolve?domain=%@", name];
		return TGDemoTD_httpUrl(url);
	}
	if ([kind isEqualToString:@"internalLinkTypeProxy"]) {
		NSDictionary *proxy = type[@"proxy"];
		NSDictionary *proxyType = proxy[@"type"];
		NSString *proxyKind = proxyType[@"@type"];
		NSString *server = [NSString stringWithFormat:@"server=%@&port=%@", TGDemoQueryValue(proxy[@"server"]), TGDemoQueryValue(proxy[@"port"])];
		NSString *path = nil;
		NSString *query = nil;
		if ([proxyKind isEqualToString:@"proxyTypeMtproto"]) {
			path = @"proxy";
			query = [NSString stringWithFormat:@"%@&secret=%@", server, TGDemoQueryValue(proxyType[@"secret"])];
		} else if ([proxyKind isEqualToString:@"proxyTypeSocks5"]) {
			path = @"socks";
			query = [NSString stringWithFormat:@"%@&user=%@&pass=%@", server, TGDemoQueryValue(proxyType[@"username"]), TGDemoQueryValue(proxyType[@"password"])];
		} else {
			return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: proxy type %@ is not mocked", proxyKind]);
		}
		NSString *url = isHTTP ? [NSString stringWithFormat:@"https://t.me/%@?%@", path, query] : [NSString stringWithFormat:@"tg://%@?%@", path, query];
		return TGDemoTD_httpUrl(url);
	}
	return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: internal link type %@ is not mocked", kind]);
}

@end
