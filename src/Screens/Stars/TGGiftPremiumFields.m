#import "TGGiftPremiumFields.h"
#import "TGStrings.h"

NSString *TGGiftPremiumIdentifier(id dict) {
	NSString *value = dict[@"identifier"];
	return value ?: @"";
}

NSString *TGGiftPremiumTitle(id dict) {
	NSString *value = dict[@"title"];
	return value ?: @"";
}

NSString *TGGiftPremiumDetail(id dict) {
	NSString *value = dict[@"detail"];
	return value ?: @"";
}

BOOL TGGiftPremiumIsSelected(id dict) {
	NSNumber *value = dict[@"isSelected"];
	return [value boolValue];
}