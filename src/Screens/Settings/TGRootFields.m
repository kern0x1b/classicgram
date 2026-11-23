#import "TGRootFields.h"

NSString *TGRootKey(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGRootTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGRootSubtitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

long long TGRootInt64(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

NSInteger TGRootInt(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value integerValue] : 0;
}

BOOL TGRootBool(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}
