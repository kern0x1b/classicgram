#import "TGBusinessMessageMessageFields.h"
#import "TGStrings.h"

NSString *TGBusinessMessageMessageIdentifier(id dict) {
	NSString *value = dict[@"identifier"];
	return value ?: @"";
}

BOOL TGBusinessMessageMessageIsSwitch(id dict) {
	NSNumber *value = dict[@"isSwitch"];
	return [value boolValue];
}

BOOL TGBusinessMessageMessageIsDisclosure(id dict) {
	NSNumber *value = dict[@"isDisclosure"];
	return [value boolValue];
}

BOOL TGBusinessMessageMessageIsValue(id dict) {
	NSNumber *value = dict[@"isValue"];
	return [value boolValue];
}

NSString *TGBusinessMessageMessageTitle(id dict) {
	NSString *value = dict[@"title"];
	return value ?: @"";
}

NSString *TGBusinessMessageMessageDetail(id dict) {
	NSString *value = dict[@"detail"];
	return value ?: @"";
}

BOOL TGBusinessMessageMessageOn(id dict) {
	NSNumber *value = dict[@"on"];
	return [value boolValue];
}