#import "TDRuntime.h"
#import "TGBase64.h"
#import "TGTDLibInt64.h"

static id TDDecodeElement(id element, TDValueKind kind, Class base) {
	switch (kind) {
		case TDValueKindInt32:
		case TDValueKindInt53:
		case TDValueKindInt64:
			return @(TGTDLibInt64(element));
		case TDValueKindDouble:
			return [element isKindOfClass:NSNumber.class] ? element : @0;
		case TDValueKindBool:
			return [element isKindOfClass:NSNumber.class] ? @([element boolValue]) : @NO;
		case TDValueKindString:
			return [element isKindOfClass:NSString.class] ? element : @"";
		case TDValueKindBytes:
			return TGBase64Decode(element) ?: [NSData data];
		case TDValueKindObject:
			return [base objectWithJSON:element];
	}
	return nil;
}

static id TDEncodeElement(id element, TDValueKind kind) {
	switch (kind) {
		case TDValueKindInt32:
		case TDValueKindInt53:
		case TDValueKindDouble:
		case TDValueKindBool:
		case TDValueKindString:
			return element;
		case TDValueKindInt64:
			return [element isKindOfClass:NSNumber.class] ? [element stringValue] : nil;
		case TDValueKindBytes:
			return [element isKindOfClass:NSData.class] ? TGBase64Encode(element) : nil;
		case TDValueKindObject:
			return [element isKindOfClass:TDObject.class] ? [element jsonRepresentation] : nil;
	}
	return element;
}

static NSArray *TDDecodeArray(id raw, TDValueKind kind, Class base) {
	if (![raw isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:[raw count]];
	for (id element in raw) {
		id decoded = TDDecodeElement(element, kind, base);
		if (decoded)
			[out addObject:decoded];
	}
	return out;
}

static NSArray *TDEncodeArray(NSArray *values, TDValueKind kind) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:values.count];
	for (id element in values) {
		id encoded = TDEncodeElement(element, kind);
		if (encoded)
			[out addObject:encoded];
	}
	return out;
}

int32_t TDReadInt32(NSDictionary *json, NSString *key) {
	return (int32_t)TGTDLibInt64(json[key]);
}

int64_t TDReadInt64(NSDictionary *json, NSString *key) {
	return TGTDLibInt64(json[key]);
}

double TDReadDouble(NSDictionary *json, NSString *key) {
	id value = json[key];
	return [value isKindOfClass:NSNumber.class] ? [value doubleValue] : 0;
}

BOOL TDReadBool(NSDictionary *json, NSString *key) {
	id value = json[key];
	return [value isKindOfClass:NSNumber.class] ? [value boolValue] : NO;
}

NSString *TDReadString(NSDictionary *json, NSString *key) {
	id value = json[key];
	return [value isKindOfClass:NSString.class] ? value : @"";
}

NSData *TDReadBytes(NSDictionary *json, NSString *key) {
	return TGBase64Decode(json[key]) ?: [NSData data];
}

id TDReadObject(NSDictionary *json, NSString *key, Class base) {
	return [base objectWithJSON:json[key]];
}

NSArray *TDReadArray(NSDictionary *json, NSString *key, TDValueKind kind, Class base) {
	return TDDecodeArray(json[key], kind, base);
}

NSArray *TDReadMatrix(NSDictionary *json, NSString *key, TDValueKind kind, Class base) {
	id raw = json[key];
	if (![raw isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:[raw count]];
	for (id row in raw)
		[rows addObject:TDDecodeArray(row, kind, base)];
	return rows;
}

NSString *TDTypeNameOf(id json) {
	if (![json isKindOfClass:NSDictionary.class])
		return nil;
	id type = ((NSDictionary *)json)[@"@type"];
	return [type isKindOfClass:NSString.class] ? type : nil;
}

BOOL TDObjectIsOfClass(id json, Class cls) {
	NSString *name = TDTypeNameOf(json);
	return name && [name isEqualToString:[cls tdTypeName]];
}

NSString *TDExtraOf(id json) {
	if (![json isKindOfClass:NSDictionary.class])
		return nil;
	id extra = ((NSDictionary *)json)[@"@extra"];
	return [extra isKindOfClass:NSString.class] ? extra : nil;
}

NSDictionary *TDWithExtra(NSDictionary *json, NSString *extra) {
	NSMutableDictionary *out = [json mutableCopy];
	out[@"@extra"] = extra;
	return out;
}

void TDWriteInt32(NSMutableDictionary *json, NSString *key, int32_t value) {
	json[key] = @(value);
}

void TDWriteInt53(NSMutableDictionary *json, NSString *key, int64_t value) {
	json[key] = @(value);
}

void TDWriteInt64(NSMutableDictionary *json, NSString *key, int64_t value) {
	json[key] = [@(value) stringValue];
}

void TDWriteDouble(NSMutableDictionary *json, NSString *key, double value) {
	json[key] = @(value);
}

void TDWriteBool(NSMutableDictionary *json, NSString *key, BOOL value) {
	json[key] = @(value);
}

void TDWriteString(NSMutableDictionary *json, NSString *key, NSString *value) {
	if (value)
		json[key] = value;
}

void TDWriteBytes(NSMutableDictionary *json, NSString *key, NSData *value) {
	if (value)
		json[key] = TGBase64Encode(value);
}

void TDWriteObject(NSMutableDictionary *json, NSString *key, TDObject *value) {
	if (value)
		json[key] = [value jsonRepresentation];
}

void TDWriteArray(NSMutableDictionary *json, NSString *key, TDValueKind kind, NSArray *value) {
	if (value)
		json[key] = TDEncodeArray(value, kind);
}

void TDWriteMatrix(NSMutableDictionary *json, NSString *key, TDValueKind kind, NSArray *value) {
	if (!value)
		return;
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:value.count];
	for (NSArray *row in value)
		[rows addObject:TDEncodeArray(row, kind)];
	json[key] = rows;
}
