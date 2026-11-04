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

BOOL TGStarsGiftSettingIsOn(TDGiftSettings *settings, TGStarsGiftSetting setting) {
	TDAcceptedGiftTypes *accepted = settings.acceptedGiftTypes;
	switch (setting) {
		case TGStarsGiftSettingShowButton:
			return settings.showGiftButton;
		case TGStarsGiftSettingUnlimited:
			return accepted.unlimitedGifts;
		case TGStarsGiftSettingLimited:
			return accepted.limitedGifts;
		case TGStarsGiftSettingUpgraded:
			return accepted.upgradedGifts;
		case TGStarsGiftSettingFromChannels:
			return accepted.giftsFromChannels;
		case TGStarsGiftSettingPremiumSubscription:
			return accepted.premiumSubscription;
	}
	return NO;
}

TDGiftSettings *TGStarsGiftSettingsByChanging(TDGiftSettings *settings, TGStarsGiftSetting setting, BOOL on) {
	BOOL showButton = settings.showGiftButton;
	TDAcceptedGiftTypes *current = settings.acceptedGiftTypes;
	BOOL unlimited = current.unlimitedGifts;
	BOOL limited = current.limitedGifts;
	BOOL upgraded = current.upgradedGifts;
	BOOL fromChannels = current.giftsFromChannels;
	BOOL premium = current.premiumSubscription;
	switch (setting) {
		case TGStarsGiftSettingShowButton:
			showButton = on;
			break;
		case TGStarsGiftSettingUnlimited:
			unlimited = on;
			break;
		case TGStarsGiftSettingLimited:
			limited = on;
			break;
		case TGStarsGiftSettingUpgraded:
			upgraded = on;
			break;
		case TGStarsGiftSettingFromChannels:
			fromChannels = on;
			break;
		case TGStarsGiftSettingPremiumSubscription:
			premium = on;
			break;
	}
	TDAcceptedGiftTypes *accepted = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:unlimited limitedGifts:limited upgradedGifts:upgraded giftsFromChannels:fromChannels premiumSubscription:premium];
	return [[TDGiftSettings alloc] initWithShowGiftButton:showButton acceptedGiftTypes:accepted];
}

BOOL TGStarsSubscriptionIsBot(TDStarSubscription *subscription) {
	return [subscription.type isKindOfClass:TDStarSubscriptionTypeBot.class];
}

NSString *_Nullable TGStarsSubscriptionBotTitle(TDStarSubscription *subscription) {
	return [subscription.type isKindOfClass:TDStarSubscriptionTypeBot.class] ? ((TDStarSubscriptionTypeBot *)subscription.type).title : nil;
}

BOOL TGStarsSubscriptionCanReuse(TDStarSubscription *subscription) {
	return [subscription.type isKindOfClass:TDStarSubscriptionTypeChannel.class] && ((TDStarSubscriptionTypeChannel *)subscription.type).canReuse;
}
