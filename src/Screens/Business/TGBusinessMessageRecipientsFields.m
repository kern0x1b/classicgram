#import "TGBusinessMessageRecipientsFields.h"
#import "TGStrings.h"

NSString *TGBusinessMessageRecipientsIdentifier(id dict) {
	NSString *value = dict[@"identifier"];
	return value ?: @"";
}

BOOL TGBusinessMessageRecipientsIsSwitch(id dict) {
	NSNumber *value = dict[@"isSwitch"];
	return [value boolValue];
}

BOOL TGBusinessMessageRecipientsIsDisclosure(id dict) {
	NSNumber *value = dict[@"isDisclosure"];
	return [value boolValue];
}

BOOL TGBusinessMessageRecipientsIsValue(id dict) {
	NSNumber *value = dict[@"isValue"];
	return [value boolValue];
}

NSString *TGBusinessMessageRecipientsTitle(id dict) {
	NSString *value = dict[@"title"];
	return value ?: @"";
}

NSString *TGBusinessMessageRecipientsDetail(id dict) {
	NSString *value = dict[@"detail"];
	return value ?: @"";
}

BOOL TGBusinessMessageRecipientsOn(id dict) {
	NSNumber *value = dict[@"on"];
	return [value boolValue];
}