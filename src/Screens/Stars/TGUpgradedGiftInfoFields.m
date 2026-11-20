#import "TGUpgradedGiftInfoFields.h"

NSString *TGUpgradedGiftInfoTitle(NSArray *pair) {
	return pair.firstObject;
}

NSString *TGUpgradedGiftInfoDetail(NSArray *pair) {
	return pair.count > 1 ? pair[1] : nil;
}

BOOL TGUpgradedGiftInfoIsDisclosure(NSArray *pair) {
	return pair.count > 2 && [pair[2] boolValue];
}

BOOL TGUpgradedGiftInfoIsPlain(NSArray *pair) {
	return !TGUpgradedGiftInfoIsDisclosure(pair);
}
