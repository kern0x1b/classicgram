#import "TGGiftValueFields.h"

NSString *const TGGiftValueInfoFragmentRowKind = @"fragment";

NSString *TGGiftValueTitle(NSArray *pair) {
	return pair.firstObject;
}

NSString *TGGiftValueDetail(NSArray *pair) {
	return pair.count > 1 ? pair[1] : nil;
}

BOOL TGGiftValueIsFragment(NSArray *pair) {
	return pair.count > 2 && [pair[2] isEqualToString:TGGiftValueInfoFragmentRowKind];
}

BOOL TGGiftValueIsPlain(NSArray *pair) {
	return !TGGiftValueIsFragment(pair);
}
