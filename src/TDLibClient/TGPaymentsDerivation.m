#import "TGPaymentsDerivation.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import <math.h>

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

NSString *TGPayShortType(NSString *type, NSString *prefix) {
	if (![type isKindOfClass:NSString.class])
		return @"";
	if (![type hasPrefix:prefix])
		return type;
	return [type substringFromIndex:prefix.length];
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

long long TGPayPartsTotal(NSArray<TDLabeledPricePart *> *_Nullable parts) {
	long long total = 0;
	for (TDLabeledPricePart *part in parts)
		total += part.amount;
	return total;
}

NSString *_Nullable TGPayHostedPageURL(TDPaymentProvider *_Nullable provider) {
	if (![provider isKindOfClass:TDPaymentProviderOther.class])
		return nil;
	NSURL *url = [NSURL URLWithString:((TDPaymentProviderOther *)provider).url];
	return [url.scheme isEqualToString:@"https"] && url.host.length ? url.absoluteString : nil;
}
