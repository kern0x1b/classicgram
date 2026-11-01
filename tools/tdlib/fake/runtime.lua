local HEADER = [==[#import <Foundation/Foundation.h>
#import "tg_demo_index.h"

NSString *TGDemoKeyText(id value);
id TGDemoPath(id root, NSString *path);
NSArray<NSDictionary *> *TGDemoSort(NSArray<NSDictionary *> *items, NSArray<NSArray *> *keys);
NSDictionary *TGDemoAnswerList(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request);
NSDictionary *TGDemoEntity(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request);
NSDictionary *TGDemoOwned(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request);
NSDictionary *TGDemoTable(TGDemoIndex *index, NSString *table, id key, NSString *what, BOOL unmocked);
NSDictionary *TGDemoFound(NSDictionary *value, NSString *what);
NSDictionary *TGDemoDerive(TGDemoIndex *index, NSDictionary *rule, NSDictionary *request);
NSArray<NSDictionary *> *TGDemoAnnounce(TGDemoIndex *index, NSDictionary *rule, NSDictionary *request, NSMutableDictionary *announced);
NSDictionary<NSString *, NSArray<NSString *> *> *TGDemoEntityKeys(void);
NSDictionary *TGDemoStoreRules(void);
NSArray<NSString *> *TGDemoWorldFileNames(void);
NSArray<NSString *> *TGDemoDigitFields(void);
NSString *TGDemoMembersFileName(id chatID);
]==]

local SOURCE = [==[#import "tg_demo_query.h"
#import "tg_demo_typed.h"

static NSString *TGDemoQueryValue(id value) {
	NSString *text = TGDemoKeyText(value);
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

id TGDemoPath(id root, NSString *path) {
	if (!path)
		return root;
	id value = root;
	for (NSString *part in [path componentsSeparatedByString:@"."]) {
		if ([value isKindOfClass:NSArray.class]) {
			NSInteger index = part.integerValue;
			value = index >= 0 && index < (NSInteger)[value count] ? value[index] : nil;
		} else if ([value isKindOfClass:NSDictionary.class]) {
			value = value[part];
		} else {
			return nil;
		}
	}
	return [value isKindOfClass:NSNull.class] ? nil : value;
}

NSString *TGDemoKeyText(id value) {
	if ([value isKindOfClass:NSDictionary.class] || [value isKindOfClass:NSArray.class])
		return [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:value options:NSJSONWritingSortedKeys error:NULL] encoding:NSUTF8StringEncoding];
	return value ? [NSString stringWithFormat:@"%@", value] : @"";
}

static NSString *TGDemoNormal(NSString *path, id value) {
	if (![TGDemoDigitFields() containsObject:[path componentsSeparatedByString:@"."].lastObject])
		return TGDemoKeyText(value);
	NSArray<NSString *> *parts = [TGDemoKeyText(value) componentsSeparatedByCharactersInSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]];
	return [parts componentsJoinedByString:@""];
}

static BOOL TGDemoMatches(NSDictionary *item, NSDictionary *where, NSDictionary *same, NSDictionary *request) {
	for (NSString *path in where) {
		if (![TGDemoNormal(path, TGDemoPath(item, path)) isEqualToString:TGDemoNormal(path, where[path])])
			return NO;
	}
	for (NSString *path in same) {
		if (![TGDemoNormal(path, TGDemoPath(item, path)) isEqualToString:TGDemoNormal(path, TGDemoPath(request, same[path]))])
			return NO;
	}
	return YES;
}

static NSArray<NSDictionary *> *TGDemoSelect(NSArray<NSDictionary *> *items, NSDictionary *where, NSDictionary *same, NSDictionary *request) {
	NSMutableArray<NSDictionary *> *kept = [NSMutableArray array];
	for (NSDictionary *item in items) {
		if (TGDemoMatches(item, where, same, request))
			[kept addObject:item];
	}
	return kept;
}

NSArray<NSDictionary *> *TGDemoSort(NSArray<NSDictionary *> *items, NSArray<NSArray *> *keys) {
	if (keys.count == 0)
		return items;
	return [items sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(NSDictionary *first, NSDictionary *second) {
		for (NSArray *key in keys) {
			long long a = [TGDemoPath(first, key[0]) longLongValue];
			long long b = [TGDemoPath(second, key[0]) longLongValue];
			if (a != b) {
				BOOL ascending = ![key[1] boolValue];
				return (a < b) == ascending ? NSOrderedAscending : NSOrderedDescending;
			}
		}
		return NSOrderedSame;
	}];
}

static id TGDemoResolve(TGDemoIndex *index, id spec, NSDictionary *request) {
	if ([spec isKindOfClass:NSString.class])
		return TGDemoPath(request, spec);
	return TGDemoPath([index tableValue:spec[@"table"] key:spec[@"key"]], spec[@"path"]);
}

static NSDictionary *TGDemoKeysOf(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request) {
	NSMutableDictionary *keys = [NSMutableDictionary dictionary];
	for (NSString *field in spec)
		keys[field] = TGDemoResolve(index, spec[field], request) ?: [NSNull null];
	return keys;
}

NSDictionary *TGDemoEntity(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request) {
	if (spec[@"keys"])
		return [index entityOfType:spec[@"entity"] keys:TGDemoKeysOf(index, spec[@"keys"], request)];
	return TGDemoSelect([index entitiesOfType:spec[@"entity"]], spec[@"where"], spec[@"same"], request).firstObject;
}

static NSArray<NSDictionary *> *TGDemoBase(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request) {
	NSString *base = spec[@"base"];
	if ([base isEqualToString:@"entities"])
		return [index entitiesOfType:spec[@"type"]];
	if ([base isEqualToString:@"worldObjects"])
		return [index objectsOfType:spec[@"type"]];
	if ([base isEqualToString:@"messages"])
		return [index groupOfType:@"message" key:TGDemoResolve(index, spec[@"chat"], request)];
	if ([base isEqualToString:@"members"]) {
		id chat = TGDemoResolve(index, spec[@"chat"], request);
		if (spec[@"chatBase"])
			chat = @([spec[@"chatBase"] longLongValue] - [chat longLongValue]);
		return [index membersOfChat:chat];
	}
	if ([base isEqualToString:@"chatsInList"]) {
		NSString *wanted = TGDemoKeyText(TGDemoPath(request, spec[@"chatList"]));
		NSMutableArray<NSDictionary *> *ranked = [NSMutableArray array];
		for (NSDictionary *chat in [index entitiesOfType:@"chat"]) {
			for (NSDictionary *position in chat[@"positions"]) {
				if ([TGDemoKeyText(position[@"list"]) isEqualToString:wanted]) {
					[ranked addObject:@{@"chat": chat, @"order": position[@"order"] ?: @0}];
					break;
				}
			}
		}
		NSMutableArray<NSDictionary *> *chats = [NSMutableArray array];
		for (NSDictionary *entry in TGDemoSort(ranked, @[@[@"order", @YES], @[@"chat.id", @NO]]))
			[chats addObject:entry[@"chat"]];
		return chats;
	}
	return @[];
}

static NSString *TGDemoText(NSDictionary *item, NSDictionary *map) {
	NSDictionary *content = item[@"content"];
	NSString *type = content[@"@type"] ?: @"";
	NSString *path = map[type] ?: map[@"default"];
	return path ? TGDemoKeyText(TGDemoPath(content, path)) : @"";
}

static BOOL TGDemoKept(NSDictionary *item, NSDictionary *spec, NSDictionary *request) {
	if (!TGDemoMatches(item, spec[@"where"], spec[@"same"], request))
		return NO;
	NSDictionary *pinned = spec[@"pinnedFilter"];
	if (pinned && [TGDemoKeyText(TGDemoPath(request, pinned[@"path"])) isEqualToString:pinned[@"value"]] && !TGDemoMatches(item, pinned[@"where"], nil, request))
		return NO;
	id query = spec[@"query"] ? TGDemoPath(request, spec[@"query"]) : nil;
	if (!query)
		return YES;
	if ([query length] == 0)
		return [spec[@"emptyQueryMatches"] boolValue];
	return [TGDemoText(item, spec[@"text"]) rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound;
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

NSDictionary *TGDemoAnswerList(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request) {
	NSDictionary *requires = spec[@"requires"];
	if (requires && ![index entityOfType:requires[@"entity"] keys:TGDemoKeysOf(index, requires[@"keys"], request)])
		return TGDemoTD_error(404, requires[@"missing"]);
	NSMutableArray<NSDictionary *> *kept = [NSMutableArray array];
	for (NSDictionary *item in TGDemoBase(index, spec, request)) {
		if (TGDemoKept(item, spec, request))
			[kept addObject:item];
	}
	NSArray<NSDictionary *> *sorted = TGDemoSort(kept, spec[@"sort"]);
	NSString *notFound = [NSString stringWithFormat:@"%@ not found", spec[@"notFound"]];
	if (spec[@"nearest"]) {
		long long date = [TGDemoPath(request, spec[@"nearest"]) longLongValue];
		NSDictionary *found = sorted.firstObject;
		for (NSDictionary *message in sorted) {
			if ([message[@"date"] longLongValue] <= date)
				found = message;
		}
		return found ?: TGDemoTD_error(404, notFound);
	}
	if ([spec[@"first"] boolValue])
		return sorted.firstObject ?: TGDemoTD_error(404, notFound);
	NSString *paging = spec[@"paging"];
	NSInteger total = (NSInteger)sorted.count;
	NSInteger limit = spec[@"limit"] ? [TGDemoPath(request, spec[@"limit"]) integerValue] : total;
	NSArray<NSDictionary *> *page = sorted;
	id next = @"";
	if ([paging isEqualToString:@"history"]) {
		long long from = spec[@"from"] ? [TGDemoPath(request, spec[@"from"]) longLongValue] : 0;
		long long offset = spec[@"offset"] ? [TGDemoPath(request, spec[@"offset"]) longLongValue] : 0;
		page = TGDemoPage(TGDemoSort(sorted, @[@[@"id", @NO]]), from, offset, limit);
	} else if ([paging isEqualToString:@"search"]) {
		long long from = spec[@"from"] ? [TGDemoPath(request, spec[@"from"]) longLongValue] : 0;
		NSMutableArray<NSDictionary *> *taken = [NSMutableArray array];
		for (NSDictionary *message in sorted) {
			if (from != 0 && [message[@"id"] longLongValue] >= from)
				continue;
			if ((NSInteger)taken.count == limit)
				break;
			[taken addObject:message];
		}
		page = taken;
		next = taken.count < sorted.count ? (taken.lastObject[@"id"] ?: @0) : @0;
	} else if ([paging isEqualToString:@"limit"]) {
		page = [sorted subarrayWithRange:NSMakeRange(0, MIN((NSUInteger)MAX(limit, 0), sorted.count))];
	} else if ([paging isEqualToString:@"slice"]) {
		NSUInteger start = MIN((NSUInteger)[TGDemoPath(request, spec[@"offset"]) integerValue], sorted.count);
		NSUInteger length = MIN((NSUInteger)[TGDemoPath(request, spec[@"limit"]) integerValue], sorted.count - start);
		page = [sorted subarrayWithRange:NSMakeRange(start, length)];
	}
	NSMutableDictionary *wrapper = [NSMutableDictionary dictionaryWithDictionary:spec[@"constants"] ?: @{}];
	wrapper[@"@type"] = spec[@"wrapper"];
	if (spec[@"count"])
		wrapper[spec[@"count"]] = @((int)total);
	if (spec[@"list"]) {
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *item in page)
			[items addObject:spec[@"ids"] ? (item[@"id"] ?: @0) : item];
		wrapper[spec[@"list"]] = items;
	}
	if (spec[@"next"])
		wrapper[spec[@"next"]] = next;
	return wrapper;
}

NSDictionary *TGDemoOwned(TGDemoIndex *index, NSDictionary *spec, NSDictionary *request) {
	if (spec[@"members"])
		return TGDemoSelect([index membersOfChat:TGDemoResolve(index, spec[@"members"], request)], nil, spec[@"same"], request).firstObject;
	return [index tableValue:spec[@"table"] key:TGDemoPath(request, spec[@"key"])];
}

NSDictionary *TGDemoTable(TGDemoIndex *index, NSString *table, id key, NSString *what, BOOL unmocked) {
	NSDictionary *value = [index tableValue:table key:key];
	if (value)
		return value;
	if (unmocked)
		return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: %@ %@ is not mocked", table, TGDemoKeyText(key)]);
	return TGDemoTD_error(404, [NSString stringWithFormat:@"%@ not found", what]);
}

NSDictionary *TGDemoFound(NSDictionary *value, NSString *what) {
	return value ?: TGDemoTD_error(404, [NSString stringWithFormat:@"%@ not found", what]);
}

static id TGDemoExpand(id value, id scope, NSDictionary *raw, BOOL *missing) {
	if ([value isKindOfClass:NSString.class]) {
		NSString *text = value;
		if ([text hasPrefix:@"$"]) {
			id found = TGDemoPath(scope, [text substringFromIndex:1]);
			if (!found)
				*missing = YES;
			return found;
		}
		if ([text rangeOfString:@"{"].location == NSNotFound)
			return text;
		NSArray<NSString *> *pieces = [text componentsSeparatedByString:@"{"];
		NSMutableString *out = [pieces.firstObject mutableCopy];
		for (NSString *piece in [pieces subarrayWithRange:NSMakeRange(1, pieces.count - 1)]) {
			NSRange close = [piece rangeOfString:@"}"];
			if (close.location == NSNotFound) {
				[out appendFormat:@"{%@", piece];
				continue;
			}
			NSString *name = [piece substringToIndex:close.location];
			id replacement = raw[name];
			if (!replacement) {
				id found = TGDemoPath(scope, name);
				if (!found) {
					*missing = YES;
					return nil;
				}
				replacement = TGDemoQueryValue(found);
			}
			[out appendFormat:@"%@%@", replacement, [piece substringFromIndex:close.location + 1]];
		}
		return out;
	}
	if ([value isKindOfClass:NSDictionary.class]) {
		NSMutableDictionary *out = [NSMutableDictionary dictionary];
		for (NSString *key in value) {
			id item = TGDemoExpand(value[key], scope, raw, missing);
			if (!item)
				return nil;
			out[key] = item;
		}
		return out;
	}
	if ([value isKindOfClass:NSArray.class]) {
		NSMutableArray *out = [NSMutableArray array];
		for (id item in value) {
			id expanded = TGDemoExpand(item, scope, raw, missing);
			if (!expanded)
				return nil;
			[out addObject:expanded];
		}
		return out;
	}
	return value;
}

static NSString *TGDemoLinkURL(NSDictionary *type, NSDictionary *links, BOOL isHTTP, BOOL *missing) {
	NSDictionary *spec = links[TGDemoKeyText(type[@"@type"])];
	NSDictionary *kind = spec;
	if (spec[@"kinds"])
		kind = spec[@"kinds"][TGDemoKeyText(TGDemoPath(type, spec[@"by"])[@"@type"])];
	if (!kind) {
		*missing = YES;
		return nil;
	}
	NSMutableDictionary *parts = [NSMutableDictionary dictionary];
	parts[@"path"] = kind[@"path"] ?: @"";
	if (kind[@"query"]) {
		id query = TGDemoExpand(kind[@"query"], type, nil, missing);
		if (!query)
			return nil;
		parts[@"query"] = query;
	}
	return TGDemoExpand(isHTTP ? spec[@"http"] : spec[@"tg"], type, parts, missing);
}

NSDictionary *TGDemoDerive(TGDemoIndex *index, NSDictionary *rule, NSDictionary *request) {
	BOOL missing = NO;
	id scope = request;
	NSDictionary *raw = nil;
	if (rule[@"link"]) {
		NSString *url = TGDemoLinkURL(request[@"type"], rule[@"links"], [TGDemoPath(request, @"is_http") boolValue], &missing);
		if (!url)
			return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: %@ is not mocked", TGDemoKeyText(request[@"type"][@"@type"])]);
		raw = @{@"link": url};
	}
	if (rule[@"entity"]) {
		scope = TGDemoEntity(index, rule, request);
		if (!scope)
			return TGDemoTD_error(404, rule[@"missing"]);
	}
	if (rule[@"members"]) {
		NSDictionary *members = rule[@"members"];
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *member in TGDemoSelect([index membersOfChat:TGDemoPath(request, members[@"chat"])], members[@"where"], nil, request)) {
			BOOL skipped = NO;
			id item = TGDemoExpand(members[@"item"], member, nil, &skipped);
			if (item && !skipped)
				[items addObject:item];
		}
		NSMutableDictionary *withItems = [request mutableCopy];
		withItems[@"items"] = items;
		scope = withItems;
	}
	id value = TGDemoExpand(rule[@"template"], scope, raw, &missing);
	if (value && !missing)
		return value;
	if (rule[@"missing"])
		return TGDemoTD_error(404, rule[@"missing"]);
	return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: %@ is not mocked", rule[@"name"]]);
}

static NSArray<NSDictionary *> *TGDemoGroupUpdates(TGDemoIndex *index, NSDictionary *chat, NSDictionary *groups) {
	NSDictionary *type = chat[@"type"];
	NSDictionary *spec = groups[TGDemoKeyText(type[@"@type"])];
	NSDictionary *group = spec ? [index entityOfType:spec[@"type"] keys:@{@"id": TGDemoPath(type, spec[@"id"]) ?: [NSNull null]}] : nil;
	if (!group)
		return @[];
	BOOL missing = NO;
	id update = TGDemoExpand(spec[@"update"], @{@"group": group}, nil, &missing);
	return update ? @[update] : @[];
}

NSArray<NSDictionary *> *TGDemoAnnounce(TGDemoIndex *index, NSDictionary *rule, NSDictionary *request, NSMutableDictionary *announced) {
	NSArray<NSDictionary *> *base = rule[@"set"] ? TGDemoBase(index, rule[@"set"], request) : [index objectsOfType:rule[@"type"]];
	NSArray<NSDictionary *> *items = rule[@"filter"] ? TGDemoSelect(base, nil, @{rule[@"filter"]: rule[@"filter"]}, request) : base;
	NSString *type = rule[@"type"];
	NSString *key = type;
	NSUInteger skip = 0;
	NSRange range = NSMakeRange(0, items.count);
	if (rule[@"missing"]) {
		key = rule[@"cursor"] ? [NSString stringWithFormat:@"%@/%@", type, TGDemoKeyText(TGDemoPath(request, rule[@"cursor"]))] : type;
		skip = MIN((NSUInteger)[announced[key] unsignedIntegerValue], items.count);
		NSInteger limit = MAX([TGDemoPath(request, rule[@"limit"]) integerValue], 0);
		range = NSMakeRange(skip, MIN((NSUInteger)limit, items.count - skip));
	}
	NSMutableArray<NSDictionary *> *updates = [NSMutableArray array];
	BOOL missing = NO;
	for (NSDictionary *item in [items subarrayWithRange:range]) {
		if (rule[@"groups"])
			[updates addObjectsFromArray:TGDemoGroupUpdates(index, item, rule[@"groups"])];
		id update = rule[@"item"] ? TGDemoExpand(rule[@"item"], @{@"item": item}, nil, &missing) : item;
		if (update)
			[updates addObject:update];
		if (rule[@"each"]) {
			for (NSDictionary *position in item[rule[@"each"][@"field"]]) {
				id each = TGDemoExpand(rule[@"each"][@"item"], @{@"item": item, @"each": position}, nil, &missing);
				if (each)
					[updates addObject:each];
			}
		}
	}
	if (!rule[@"missing"])
		return updates;
	NSUInteger loaded = 0;
	for (NSDictionary *update in updates) {
		if ([update[@"@type"] isEqualToString:type])
			loaded++;
	}
	if (loaded == 0)
		return nil;
	announced[key] = @(skip + loaded);
	if (rule[@"count"] && updates.count > 0) {
		id count = TGDemoExpand(rule[@"count"], @{@"total": @(base.count)}, nil, &missing);
		if (count)
			[updates insertObject:count atIndex:0];
	}
	return updates;
}
]==]

function header()
    return HEADER
end

function source()
    return SOURCE
end
