#import "TGAutoDownloadKindFields.h"

NSString *TGAutoDownloadKindTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGAutoDownloadKindDetail(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

BOOL TGAutoDownloadKindValue(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}
