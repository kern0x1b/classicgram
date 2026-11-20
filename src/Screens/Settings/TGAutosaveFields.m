#import "TGAutosaveFields.h"

NSString *TGAutosaveIdentifier(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGAutosaveTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGAutosaveDetail(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

BOOL TGAutosaveOn(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

BOOL TGAutosaveIsPlaceholder(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

BOOL TGAutosaveIsException(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}
