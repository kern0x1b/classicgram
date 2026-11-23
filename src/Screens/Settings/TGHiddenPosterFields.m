#import "TGHiddenPosterFields.h"
#import "TGStrings.h"

long long TGHiddenPosterId(id value) {
	return [value longLongValue];
}

NSString *TGHiddenPosterName(id value) {
	return [value isKindOfClass:[NSString class]] ? value : TGStr_User_DeletedAccount();
}
