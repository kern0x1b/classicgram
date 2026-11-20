#import "TGBusinessMessageScheduleFields.h"
#import "TGStrings.h"

NSString *TGBusinessMessageScheduleIdentifier(id dict) {
	NSString *value = dict[@"identifier"];
	return value ?: @"";
}

BOOL TGBusinessMessageScheduleIsSwitch(id dict) {
	NSNumber *value = dict[@"isSwitch"];
	return [value boolValue];
}

BOOL TGBusinessMessageScheduleIsDisclosure(id dict) {
	NSNumber *value = dict[@"isDisclosure"];
	return [value boolValue];
}

BOOL TGBusinessMessageScheduleIsValue(id dict) {
	NSNumber *value = dict[@"isValue"];
	return [value boolValue];
}

NSString *TGBusinessMessageScheduleTitle(id dict) {
	NSString *value = dict[@"title"];
	return value ?: @"";
}

NSString *TGBusinessMessageScheduleDetail(id dict) {
	NSString *value = dict[@"detail"];
	return value ?: @"";
}

BOOL TGBusinessMessageScheduleOn(id dict) {
	NSNumber *value = dict[@"on"];
	return [value boolValue];
}