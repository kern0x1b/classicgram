#import "TDLib.h"
#import "TGStarsDerivation.h"

long long TGStarsUpgradeStarCountForPreview(TDGiftUpgradePreview *preview) {
	NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
	long long effective = 0;
	NSTimeInterval effectiveDate = -1;
	BOOL found = NO;
	NSArray<TDGiftUpgradePrice *> *series = [preview.prices arrayByAddingObjectsFromArray:preview.nextPrices];
	for (TDGiftUpgradePrice *price in series) {
		NSTimeInterval date = price.date;
		if (date <= now && date >= effectiveDate) {
			effective = price.starCount;
			effectiveDate = date;
			found = YES;
		}
	}
	if (found)
		return effective;
	return preview.prices.firstObject.starCount;
}

TDUpgradedGift *_Nullable TGStarsReceivedUpgradedGift(TDReceivedGift *received) {
	return [received.gift isKindOfClass:TDSentGiftUpgraded.class] ? ((TDSentGiftUpgraded *)received.gift).gift : nil;
}

TDGift *_Nullable TGStarsReceivedRegularGift(TDReceivedGift *received) {
	return [received.gift isKindOfClass:TDSentGiftRegular.class] ? ((TDSentGiftRegular *)received.gift).gift : nil;
}
