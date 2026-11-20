#import "TGProxyFields.h"

NSString *TGProxyIdentifier(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGProxyTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGProxySubtitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

BOOL TGProxyChecked(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

BOOL TGProxyRemovable(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

BOOL TGProxyIsDirect(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

BOOL TGProxyIsProxy(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}
