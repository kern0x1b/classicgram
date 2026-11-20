#import "TGTopicInfoFields.h"

NSString *TGTopicInfoTitle(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : @"";
}

NSString *TGTopicInfoDetail(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

BOOL TGTopicInfoFlag(id value) {
	return [value isKindOfClass:[NSNumber class]] && [value boolValue];
}
