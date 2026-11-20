#import "TGPremiumListFields.h"

NSString *TGPremiumListTitle(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : @" ";
}

NSString *TGPremiumListDetail(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : nil;
}

static BOOL TGPremiumListKindIs(id kind, NSInteger expected) {
	return [kind isKindOfClass:[NSNumber class]] && [kind integerValue] == expected;
}

BOOL TGPremiumListIsPlain(id kind) {
	return TGPremiumListKindIs(kind, TGPremiumRowPlain);
}

BOOL TGPremiumListIsTappable(id kind) {
	return TGPremiumListKindIs(kind, TGPremiumRowTappable);
}

BOOL TGPremiumListIsLevel(id kind) {
	return TGPremiumListKindIs(kind, TGPremiumRowLevel);
}

BOOL TGPremiumListIsLoadMore(id kind) {
	return TGPremiumListKindIs(kind, TGPremiumRowLoadMore);
}
