#import "tg_demo_index.h"
#import "tg_demo_query.h"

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

@implementation TGDemoIndex {
	NSMutableDictionary *_objects;
	NSMutableDictionary *_entities;
	NSMutableDictionary *_tables;
	NSMutableDictionary *_groups;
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
		_objects = [NSMutableDictionary dictionary];
		_entities = [NSMutableDictionary dictionary];
		_tables = [NSMutableDictionary dictionary];
		_groups = [NSMutableDictionary dictionary];
		for (NSString *type in TGDemoEntityKeys())
			_entities[type] = [NSMutableDictionary dictionary];
		NSMutableArray *all = [NSMutableArray array];
		for (NSString *file in TGDemoWorldFileNames()) {
			for (NSString *line in TGDemoScenarioLines(file))
				[all addObject:TGDemoParse(line)];
		}
		for (NSMutableDictionary *object in all)
			[self addTopLevel:object];
		for (NSMutableDictionary *object in all)
			[self indexNested:object];
		[self orderGroups];
	}
	return self;
}

- (void)addTopLevel:(NSMutableDictionary *)object {
	NSString *type = object[@"@type"];
	if (!type)
		return;
	if (!_objects[type])
		_objects[type] = [NSMutableArray array];
	[_objects[type] addObject:object];
	NSDictionary *rule = TGDemoStoreRules()[type];
	if (rule[@"table"])
		[self tableNamed:rule[@"table"]][TGDemoKeyText(TGDemoPath(object, rule[@"key"]))] = TGDemoPath(object, rule[@"value"]);
	if (rule[@"group"]) {
		if (!_groups[type])
			_groups[type] = [NSMutableDictionary dictionary];
		NSString *key = TGDemoKeyText(object[rule[@"group"]]);
		if (!_groups[type][key])
			_groups[type][key] = [NSMutableArray array];
		[_groups[type][key] addObject:object];
	}
	[self indexEntity:object];
}

- (void)indexNested:(id)node {
	if ([node isKindOfClass:NSArray.class]) {
		for (id child in node)
			[self indexNested:child];
		return;
	}
	if (![node isKindOfClass:NSDictionary.class])
		return;
	NSString *type = node[@"@type"];
	if (type) {
		if ([TGDemoStoreRules()[type][@"place"] boolValue])
			TGDemoPlaceFile(node);
		[self indexEntity:node];
	}
	for (id child in [node allValues])
		[self indexNested:child];
}

- (void)indexEntity:(NSDictionary *)object {
	NSString *type = object[@"@type"];
	NSString *key = [self keyFrom:object type:type];
	if (key && !_entities[type][key])
		_entities[type][key] = object;
}

- (NSString *)keyFrom:(NSDictionary *)values type:(NSString *)type {
	NSArray<NSString *> *fields = type ? TGDemoEntityKeys()[type] : nil;
	NSMutableArray<NSString *> *parts = [NSMutableArray array];
	for (NSString *field in fields) {
		id value = values[field];
		if (!value || [value isKindOfClass:NSNull.class])
			return nil;
		[parts addObject:TGDemoKeyText(value)];
	}
	return fields ? [parts componentsJoinedByString:@"/"] : nil;
}

- (NSMutableDictionary *)tableNamed:(NSString *)table {
	if (!_tables[table])
		_tables[table] = [NSMutableDictionary dictionary];
	return _tables[table];
}

- (void)orderGroups {
	for (NSString *type in _groups) {
		NSDictionary *rule = TGDemoStoreRules()[type];
		for (NSString *key in [_groups[type] allKeys]) {
			NSArray<NSDictionary *> *ordered = TGDemoSort(_groups[type][key], @[@[rule[@"order"], @NO]]);
			_groups[type][key] = [ordered mutableCopy];
			NSDictionary *last = rule[@"last"];
			NSMutableDictionary *owner = last ? (NSMutableDictionary *)[self entityOfType:last[@"entity"] keys:@{TGDemoEntityKeys()[last[@"entity"]].firstObject: key}] : nil;
			if (owner)
				owner[last[@"field"]] = ordered.lastObject;
		}
	}
}

- (NSArray<NSDictionary *> *)objectsOfType:(NSString *)type {
	return _objects[type] ?: @[];
}

- (NSArray<NSDictionary *> *)entitiesOfType:(NSString *)type {
	NSDictionary *table = _entities[type];
	NSMutableArray<NSDictionary *> *list = [NSMutableArray array];
	for (NSString *key in [table.allKeys sortedArrayUsingSelector:@selector(compare:)])
		[list addObject:table[key]];
	return list;
}

- (NSDictionary *)entityOfType:(NSString *)type keys:(NSDictionary *)keys {
	NSString *key = [self keyFrom:keys type:type];
	return key ? _entities[type][key] : nil;
}

- (NSArray<NSDictionary *> *)groupOfType:(NSString *)type key:(id)key {
	return _groups[type][TGDemoKeyText(key)] ?: @[];
}

- (NSDictionary *)tableValue:(NSString *)table key:(id)key {
	return _tables[table][TGDemoKeyText(key)];
}

- (NSArray<NSDictionary *> *)membersOfChat:(id)chatID {
	NSMutableArray<NSDictionary *> *members = [NSMutableArray array];
	for (NSString *line in TGDemoScenarioLines(TGDemoMembersFileName(chatID)))
		[members addObject:TGDemoParse(line)];
	return members;
}

@end
