function strict_header()
    return [==[
#import <Foundation/Foundation.h>
#import "TDAnswer.h"
#import "TDRuntime.h"
#import "TDRegistry.h"

@class TDError;

NS_ASSUME_NONNULL_BEGIN

@interface TDObject (StrictDecode)

+ (nullable instancetype)objectWithJSON:(nullable id)json error:(TDError * _Nullable * _Nonnull)error;
+ (BOOL)validateJSON:(nullable id)json error:(TDError * _Nullable * _Nonnull)error;

@end

#ifdef __cplusplus
extern "C" {
#endif

BOOL TDStrictValidateVariant(id _Nullable json, NSString *owner, NSString *typeName, TDError * _Nullable * _Nonnull error);
Class _Nullable TDStrictVariantClass(id _Nullable json, Class base, TDError * _Nullable * _Nonnull error);
BOOL TDStrictValidateField(NSDictionary *json, NSString *key, TDValueKind kind, NSUInteger depth, Class _Nullable base, NSString *owner, TDError * _Nullable * _Nonnull error);

#ifdef __cplusplus
}
#endif

NS_ASSUME_NONNULL_END
]==]
end

function strict_implementation()
    return [==[
#import "TDStrictDecode.h"
#import "TDError.h"
#import "TDObject.h"
#import <CoreFoundation/CoreFoundation.h>

static const int32_t TDStrictDecodeErrorCode = 500;

static NSString *TDStrictJSONType(id value) {
	if (!value)
		return @"missing";
	if (value == NSNull.null)
		return @"null";
	if ([value isKindOfClass:NSDictionary.class])
		return @"object";
	if ([value isKindOfClass:NSArray.class])
		return @"array";
	if ([value isKindOfClass:NSString.class])
		return @"string";
	if ([value isKindOfClass:NSNumber.class])
		return CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID() ? @"boolean" : @"number";
	return @"unknown";
}

static NSString *TDStrictExpected(TDValueKind kind) {
	switch (kind) {
		case TDValueKindInt32:
		case TDValueKindInt53:
		case TDValueKindDouble:
			return @"number";
		case TDValueKindInt64:
		case TDValueKindString:
		case TDValueKindBytes:
			return @"string";
		case TDValueKindBool:
			return @"boolean";
		case TDValueKindObject:
			return @"object";
	}
	return @"unknown";
}

static NSString *TDStrictVariantName(id type) {
	if (!type)
		return @"missing @type";
	if ([type isKindOfClass:NSString.class])
		return type;
	return [TDStrictJSONType(type) stringByAppendingString:@" @type"];
}

typedef struct {
	NSString *key;
	NSInteger row;
	NSInteger column;
} TDStrictFieldPath;

static NSString *TDStrictPathString(TDStrictFieldPath path) {
	if (path.row < 0)
		return path.key;
	if (path.column < 0)
		return [NSString stringWithFormat:@"%@[%ld]", path.key, (long)path.row];
	return [NSString stringWithFormat:@"%@[%ld][%ld]", path.key, (long)path.row, (long)path.column];
}

static NSString *TDStrictLocation(NSString *owner, NSString *path) {
	return path.length ? [NSString stringWithFormat:@"%@.%@", owner, path] : owner;
}

static TDError *TDStrictFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TDStrictDecodeErrorCode message:message];
}

static TDError *TDStrictTypeError(NSString *owner, NSString *path, NSString *expected, id actual) {
	return TDStrictFailure([NSString stringWithFormat:@"%@ expected %@, got %@", TDStrictLocation(owner, path), expected, TDStrictJSONType(actual)]);
}

static TDError *TDStrictUnsupportedVariant(NSString *owner, id type) {
	return TDStrictFailure([NSString stringWithFormat:@"%@ unsupported variant %@", owner, TDStrictVariantName(type)]);
}

static TDError *TDStrictNested(NSString *owner, NSString *path, TDError *nested) {
	return TDStrictFailure([NSString stringWithFormat:@"%@: %@", TDStrictLocation(owner, path), nested.message ?: @"invalid object"]);
}

BOOL TDStrictValidateVariant(id json, NSString *owner, NSString *typeName, TDError **error) {
	if (![json isKindOfClass:NSDictionary.class]) {
		if (error) *error = TDStrictTypeError(owner, nil, @"object", json);
		return NO;
	}
	id type = json[@"@type"];
	if ([type isEqual:typeName])
		return YES;
	if (error) *error = TDStrictFailure([NSString stringWithFormat:@"%@ expected @type %@, got %@", owner, typeName, TDStrictVariantName(type)]);
	return NO;
}

Class TDStrictVariantClass(id json, Class base, TDError **error) {
	if (![json isKindOfClass:NSDictionary.class]) {
		if (error) *error = TDStrictTypeError(NSStringFromClass(base), nil, @"object", json);
		return Nil;
	}
	id type = json[@"@type"];
	Class target = [type isKindOfClass:NSString.class] ? TDClassForTypeName(type) : Nil;
	if (!target || ![target isSubclassOfClass:base]) {
		if (error) *error = TDStrictUnsupportedVariant(NSStringFromClass(base), type);
		return Nil;
	}
	return target;
}

static BOOL TDStrictAccepts(id value, TDValueKind kind, Class base, NSString *owner, TDStrictFieldPath path, TDError **error) {
	NSString *expected = TDStrictExpected(kind);
	if (![TDStrictJSONType(value) isEqualToString:expected]) {
		if (error) *error = TDStrictTypeError(owner, TDStrictPathString(path), expected, value);
		return NO;
	}
	if (kind != TDValueKindObject)
		return YES;
	TDError *nested = nil;
	if ([base validateJSON:value error:&nested])
		return YES;
	if (error) *error = TDStrictNested(owner, TDStrictPathString(path), nested);
	return NO;
}

BOOL TDStrictValidateField(NSDictionary *json, NSString *key, TDValueKind kind, NSUInteger depth, Class base, NSString *owner, TDError **error) {
	id value = json[key];
	if (depth == 0 && kind == TDValueKindObject && (!value || value == NSNull.null))
		return YES;
	if (!value) {
		if (error) *error = TDStrictFailure([NSString stringWithFormat:@"%@ is missing field %@", owner, key]);
		return NO;
	}
	TDStrictFieldPath field = { key, -1, -1 };
	if (depth == 0)
		return TDStrictAccepts(value, kind, base, owner, field, error);
	if (![value isKindOfClass:NSArray.class]) {
		if (error) *error = TDStrictTypeError(owner, key, @"array", value);
		return NO;
	}
	NSArray *rows = value;
	for (NSUInteger row = 0; row < rows.count; row++) {
		field.row = (NSInteger)row;
		field.column = -1;
		if (depth == 1) {
			if (!TDStrictAccepts([rows objectAtIndex:row], kind, base, owner, field, error))
				return NO;
			continue;
		}
		id cells = [rows objectAtIndex:row];
		if (![cells isKindOfClass:NSArray.class]) {
			if (error) *error = TDStrictTypeError(owner, TDStrictPathString(field), @"array", cells);
			return NO;
		}
		for (NSUInteger column = 0; column < [cells count]; column++) {
			field.column = (NSInteger)column;
			if (!TDStrictAccepts([cells objectAtIndex:column], kind, base, owner, field, error))
				return NO;
		}
	}
	return YES;
}

@implementation TDObject (StrictDecode)

+ (instancetype)objectWithJSON:(id)json error:(TDError **)error {
	if (error) *error = TDStrictFailure([NSStringFromClass(self) stringByAppendingString:@" has no strict decoder"]);
	return nil;
}

+ (BOOL)validateJSON:(id)json error:(TDError **)error {
	if (error) *error = TDStrictFailure([NSStringFromClass(self) stringByAppendingString:@" has no strict decoder"]);
	return NO;
}

@end
]==]
end
