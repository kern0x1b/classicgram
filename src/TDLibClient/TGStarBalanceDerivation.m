#import "TGStarBalanceDerivation.h"
#import "TDLib.h"

BOOL TGStarBalanceFromAmount(NSDictionary *starAmount, long long *stars, int32_t *nanos) {
	TDError *error = nil;
	TDStarAmount *amount = [TDStarAmount objectWithJSON:starAmount error:&error];
	if (!amount)
		return NO;
	*stars = amount.starCount;
	*nanos = amount.nanostarCount;
	return YES;
}
