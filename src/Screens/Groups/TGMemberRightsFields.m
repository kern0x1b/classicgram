#import "TGMemberRightsFields.h"

NSString *TGMemberRightsRowKey(id row) {
	id value = [row isKindOfClass:[NSDictionary class]] ? row[@"key"] : nil;
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

NSString *TGMemberRightsRowTitle(id row) {
	id value = [row isKindOfClass:[NSDictionary class]] ? row[@"title"] : nil;
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

BOOL TGMemberRightsRowOn(id row) {
	id value = [row isKindOfClass:[NSDictionary class]] ? row[@"on"] : nil;
	return [value isKindOfClass:[NSNumber class]] && [value boolValue];
}
