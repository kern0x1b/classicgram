#import "TGBusinessMessageEnabledFields.h"
#import "TGStrings.h"

NSString *TGBusinessMessageEnabledIdentifier(id dict) {
	NSString *value = dict[@"identifier"];
	return value ?: @"";
}

BOOL TGBusinessMessageEnabledIsSwitch(id dict) {
	NSNumber *value = dict[@"isSwitch"];
	return [value boolValue];
}

BOOL TGBusinessMessageEnabledIsDisclosure(id dict) {
	NSNumber *value = dict[@"isDisclosure"];
	return [value boolValue];
}

BOOL TGBusinessMessageEnabledIsValue(id dict) {
	NSNumber *value = dict[@"isValue"];
	return [value boolValue];
}

NSString *TGBusinessMessageEnabledTitle(id dict) {
	NSString *value = dict[@"title"];
	return value ?: @"";
}

NSString *TGBusinessMessageEnabledDetail(id dict) {
	NSString *value = dict[@"detail"];
	return value ?: @"";
}

BOOL TGBusinessMessageEnabledOn(id dict) {
	NSNumber *value = dict[@"on"];
	return [value boolValue];
}