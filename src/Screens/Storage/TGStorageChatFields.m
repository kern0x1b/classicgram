#import "TGStorageChatFields.h"
#import "TGByteFormat.h"

NSString *TGStorageChatTypeTitle(id title) {
	return [title isKindOfClass:[NSString class]] ? title : @"";
}

NSString *TGStorageChatTypeSize(id size) {
	if (![size isKindOfClass:[NSNumber class]])
		return @"";
	return TGMediaFormatBytes([size longLongValue]);
}
