#import "TGPrepaidGiveawayFields.h"
#import "TGPremiumDerivation.h"
#import "TGStrings.h"

NSString *TGPrepaidGiveawayTitle(TDGiveawayPrize *prize, NSInteger winners) {
	if (TGPremiumPrizeMonths(prize) > 0)
		return TGStr_Stats_Boosts_PrepaidGiveawayCount(winners);
	return TGStr_BoostGift_PrepaidGiveaway_StarsCount((NSInteger)TGPremiumPrizeStars(prize));
}

NSString *TGPrepaidGiveawayDetail(TDGiveawayPrize *prize, NSInteger winners) {
	NSInteger months = TGPremiumPrizeMonths(prize);
	if (months > 0)
		return TGStr_Stats_Boosts_PrepaidGiveawayMonths([@(months) stringValue]);
	return TGStr_BoostGift_PrepaidGiveaway_StarsWinners(winners);
}
