#import "TGStorageFields.h"

NSString *TGStorageFieldText(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

BOOL TGStorageFieldBool(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}
