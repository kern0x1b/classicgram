#import "TGFlattenPayments.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import <math.h>

static NSDictionary *TGFPDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGFPArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : [NSArray array];
}

static NSString *TGFPString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSInteger TGPayCurrencyExponent(NSString *currencyCode) {
	static NSSet *zeroExponentCurrencies;
	static NSSet *threeExponentCurrencies;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		zeroExponentCurrencies = [NSSet setWithObjects:
			@"BIF", @"CLP", @"DJF", @"GNF", @"ISK", @"JPY", @"KMF", @"KRW",
			@"MGA", @"PYG", @"RWF", @"UGX", @"VND", @"VUV", @"XAF", @"XOF", @"XPF", nil];
		threeExponentCurrencies = [NSSet setWithObjects:
			@"BHD", @"IQD", @"JOD", @"KWD", @"LYD", @"OMR", @"TND", nil];
	});
	NSString *code = [currencyCode isKindOfClass:NSString.class] ? currencyCode.uppercaseString : @"";
	if ([zeroExponentCurrencies containsObject:code])
		return 0;
	if ([threeExponentCurrencies containsObject:code])
		return 3;
	return 2;
}

NSString *TGPayDecimalAmount(long long minorUnitsAmount, NSString *currencyCode) {
	NSInteger exponent = TGPayCurrencyExponent(currencyCode);
	if (exponent == 0)
		return [NSString stringWithFormat:@"%lld", minorUnitsAmount];
	return [NSString stringWithFormat:@"%.*f", (int)exponent,
		minorUnitsAmount / pow(10.0, exponent)];
}

long long TGPayStars(id starAmount) {
	NSDictionary *amount = TGFPDict(starAmount);
	if (amount)
		return TGFlattenLongLong(TGFlattenDictOf(amount)[@"star_count"]);
	return [starAmount isKindOfClass:NSNumber.class] ? TGFlattenLongLong(starAmount) : 0;
}

long long TGPayStarsNanos(id starAmount) {
	NSDictionary *amount = TGFPDict(starAmount);
	if (amount)
		return TGFlattenLongLong(TGFlattenDictOf(amount)[@"nanostar_count"]);
	return 0;
}

NSNumber *TGPayPhotoFileId(id photo) {
	NSArray *sizes = TGFPArray(TGFlattenDictOf(TGFPDict(photo))[@"sizes"]);
	NSDictionary *best = nil;
	for (id entry in TGFlattenCollectionOf(sizes)) {
		NSDictionary *size = TGFPDict(entry);
		if (!size)
			continue;
		if (!best || TGFlattenIntValue(TGFlattenDictOf(size)[@"width"]) > TGFlattenIntValue(TGFlattenDictOf(best)[@"width"]))
			best = size;
	}
	NSNumber *fileId = TGFlattenDictOf(TGFPDict(TGFlattenDictOf(best)[@"photo"]))[@"id"];
	return [fileId isKindOfClass:NSNumber.class] ? fileId : nil;
}

NSString *TGPayShortType(NSString *type, NSString *prefix) {
	if (![type isKindOfClass:NSString.class] || ![type hasPrefix:prefix])
		return TGFPString(type);
	return [type substringFromIndex:TGFlattenLength(prefix)];
}

NSString *TGPayHumanType(NSString *shortType) {
	static NSDictionary *titles;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		NSString *mediaPurchase = TGStr_Stars_Transaction_MediaPurchase();
		NSString *subscription = TGStr_Stars_Transaction_Subscription();
		NSString *giftPurchase = TGStr_Stars_Transaction_GiftPurchase();
		NSString *giftSale = TGStr_Stars_Transaction_GiftSale();
		NSString *giftUpgrade = TGStr_Stars_Transaction_GiftUpgrade();
		NSString *starReaction = TGStr_Stars_Transaction_Reaction_Title();
		NSString *paid = TGStr_Stars_Transaction_Paid();
		NSString *unsupported = TGStr_Stars_Transaction_Unsupported_Title();
		titles = @{
			@"PremiumBotDeposit" : TGStr_Stars_Transaction_PremiumBotTopUp_Title(),
			@"AppStoreDeposit" : TGStr_Stars_Transaction_AppleTopUp_Title(),
			@"GooglePlayDeposit" : TGStr_Stars_Transaction_GoogleTopUp_Title(),
			@"FragmentDeposit" : TGStr_Stars_Transaction_FragmentTopUp_Title(),
			@"UserDeposit" : TGStr_Stars_Transaction_Gift_Title(),
			@"GiveawayDeposit" : TGStr_Stars_Transaction_Giveaway_Giveaway(),
			@"FragmentWithdrawal" : TGStr_Stars_Transaction_FragmentWithdrawal_Title(),
			@"TelegramAdsWithdrawal" : TGStr_Stars_Transaction_TelegramAds_Title(),
			@"TelegramApiUsage" : unsupported,
			@"BotPaidMediaPurchase" : mediaPurchase,
			@"BotPaidMediaSale" : mediaPurchase,
			@"ChannelPaidMediaPurchase" : mediaPurchase,
			@"ChannelPaidMediaSale" : mediaPurchase,
			@"BotInvoicePurchase" : unsupported,
			@"BotInvoiceSale" : unsupported,
			@"BotSubscriptionPurchase" : subscription,
			@"BotSubscriptionSale" : subscription,
			@"ChannelSubscriptionPurchase" : subscription,
			@"ChannelSubscriptionSale" : subscription,
			@"GiftAuctionBid" : TGStr_Stars_Transaction_GiftAuctionBid(),
			@"GiftPurchase" : giftPurchase,
			@"GiftPurchaseOffer" : giftPurchase,
			@"GiftTransfer" : TGStr_Stars_Transaction_GiftTransfer(),
			@"GiftOriginalDetailsDrop" : TGStr_Stars_Intro_Transaction_GiftDropOriginalDetails(),
			@"GiftSale" : giftSale,
			@"GiftUpgrade" : giftUpgrade,
			@"GiftUpgradePurchase" : giftUpgrade,
			@"UpgradedGiftPurchase" : giftPurchase,
			@"UpgradedGiftSale" : giftSale,
			@"ChannelPaidReactionSend" : starReaction,
			@"ChannelPaidReactionReceive" : starReaction,
			@"AffiliateProgramCommission" : TGStr_StarsTransaction_Commission(),
			@"PaidMessageSend" : paid,
			@"PaidMessageReceive" : paid,
			@"PaidGroupCallMessageSend" : paid,
			@"PaidGroupCallMessageReceive" : paid,
			@"PaidGroupCallReactionSend" : TGStr_Stars_Transaction_LiveStreamReaction(),
			@"PaidGroupCallReactionReceive" : TGStr_Stars_Transaction_LiveStreamReaction(),
			@"SuggestedPostPaymentSend" : unsupported,
			@"SuggestedPostPaymentReceive" : unsupported,
			@"PremiumPurchase" : TGStr_Notification_PremiumGift_Title(),
			@"BusinessBotTransferSend" : unsupported,
			@"BusinessBotTransferReceive" : unsupported,
			@"PublicPostSearch" : TGStr_Stars_Transaction_SearchFee_Title(),
			@"Unsupported" : unsupported,
		};
	});
	return titles[shortType] ?: TGStr_Stars_Transaction_Unsupported_Title();
}
