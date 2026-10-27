#import "TGChatEventsFields.h"

NSNumber *TGEventsNumber(NSDictionary *source, NSString *key) {
	id value = [source isKindOfClass:[NSDictionary class]] ? source[key] : nil;
	return [value isKindOfClass:[NSNumber class]] ? value : nil;
}

long long TGEventsLongLong(NSDictionary *source, NSString *key) {
	return [TGEventsNumber(source, key) longLongValue];
}

int TGEventsInt(NSDictionary *source, NSString *key) {
	return [TGEventsNumber(source, key) intValue];
}

NSString *TGEventsText(NSDictionary *source, NSString *key) {
	id value = [source isKindOfClass:[NSDictionary class]] ? source[key] : nil;
	return [value isKindOfClass:[NSString class]] ? value : nil;
}
