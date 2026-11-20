#import "TGDeviceFields.h"
#import "TGStrings.h"

NSString *TGDeviceIdentifier(id dict) {
	NSString *value = dict[@"identifier"];
	return value ?: @"";
}

NSString *TGDeviceTitle(id dict) {
	NSString *value = dict[@"title"];
	return value ?: @"";
}

NSString *TGDeviceDetail(id dict) {
	NSString *value = dict[@"detail"];
	return value ?: @"";
}