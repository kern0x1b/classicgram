#import "TDObject.h"
#import "TDRegistry.h"

@interface TDObject ()
@property (nonatomic, copy) NSString *typeName;
@property (nonatomic, copy) NSDictionary *rawJSON;
@property (nonatomic, assign) BOOL unknownObject;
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

// A concrete class built with plain -init (as the typed entity and type helpers do) still names its
// TDLib type, so its typeName and jsonRepresentation carry the @type that TDLib requires. Abstract classes
// have no tdTypeName and keep the empty init.
- (instancetype)init {
	NSString *name = [[self class] respondsToSelector:@selector(tdTypeName)] ? [[self class] tdTypeName] : nil;
	if (!name)
		return [super init];
	return [self initWithJSON:@{@"@type": name}];
}

- (instancetype)initWithJSON:(NSDictionary *)json {
	self = [super init];
	if (self) {
		NSString *type = json[@"@type"];
		_typeName = [type isKindOfClass:NSString.class] ? [type copy] : nil;
		_rawJSON = [json copy];
	}
	return self;
}

- (instancetype)initWithUnknownJSON:(NSDictionary *)json {
	self = [super init];
	if (self) {
		NSString *type = json[@"@type"];
		_typeName = [type isKindOfClass:NSString.class] ? [type copy] : nil;
		_rawJSON = [json copy];
		_unknownObject = YES;
	}
	return self;
}

- (BOOL)isUnknown {
	return _unknownObject;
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
