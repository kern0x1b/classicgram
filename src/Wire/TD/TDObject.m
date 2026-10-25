#import "TDObject.h"
#import "TDRegistry.h"

@interface TDObject ()
@property (nonatomic, copy) NSString *typeName;
@property (nonatomic, copy) NSDictionary *rawJSON;
@end

@implementation TDObject

+ (BOOL)isAbstract {
	return NO;
}

+ (instancetype)objectWithJSON:(id)json {
	if (![json isKindOfClass:NSDictionary.class])
		return nil;
	NSString *type = json[@"@type"];
	Class target = [type isKindOfClass:NSString.class] ? TDClassForTypeName(type) : Nil;
	if (target) {
		if (![target isSubclassOfClass:self])
			return nil;
		return [[target alloc] initWithJSON:json];
	}
	if (![self isAbstract])
		return nil;
	return [[self alloc] initWithUnknownJSON:json];
}

- (instancetype)initWithJSON:(NSDictionary *)json {
	return [super init];
}

- (instancetype)initWithUnknownJSON:(NSDictionary *)json {
	self = [super init];
	if (self) {
		NSString *type = json[@"@type"];
		_typeName = [type isKindOfClass:NSString.class] ? [type copy] : nil;
		_rawJSON = [json copy];
	}
	return self;
}

- (BOOL)isUnknown {
	return _rawJSON != nil;
}

- (NSDictionary *)jsonRepresentation {
	return _rawJSON ?: @{};
}

@end

@implementation TDFunction

+ (Class)resultClass {
	return [TDObject class];
}

@end
