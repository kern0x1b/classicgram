#import "TGFileDetailsFields.h"

NSString *TGFileDetailsIdentifier(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGFileDetailsTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGFileDetailsDetail(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

BOOL TGFileDetailsIsLink(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

BOOL TGFileDetailsIsDisclosure(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}
