#import <Foundation/Foundation.h>

static inline NSDictionary *TGFlattenDictOf(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static inline NSString *TGFlattenStringOf(id value) {
	return [value isKindOfClass:NSString.class] ? value : nil;
}

static inline NSUInteger TGFlattenLength(id value) {
	return [value respondsToSelector:@selector(length)] ? [value length] : 0;
}

static inline id TGFlattenCollectionOf(id value) {
	return [value respondsToSelector:@selector(countByEnumeratingWithState:objects:count:)] ? value : nil;
}

static inline long long TGFlattenLongLong(id value) {
	return [value respondsToSelector:@selector(longLongValue)] ? [value longLongValue] : 0;
}

static inline int TGFlattenIntValue(id value) {
	return [value respondsToSelector:@selector(intValue)] ? [value intValue] : 0;
}

static inline NSInteger TGFlattenInteger(id value) {
	return [value respondsToSelector:@selector(integerValue)] ? [value integerValue] : 0;
}

static inline double TGFlattenDouble(id value) {
	return [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : 0;
}

static inline BOOL TGFlattenBool(id value) {
	return [value respondsToSelector:@selector(boolValue)] ? [value boolValue] : NO;
}
