#import "TDLib.h"
#import "TGStarsDerivation.h"
#import "TGPaymentsDerivation.h"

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

NSString *TGStarsTransactionTypeName(TDStarTransaction *transaction) {
	return TGPayShortType(transaction.type.typeName, @"starTransactionType");
}

static TDMessageSender *TGStarsUserSender(int64_t userId) {
	return [[TDMessageSenderUser alloc] initWithUserId:userId];
}

static TDMessageSender *TGStarsChatSender(int64_t chatId) {
	return [[TDMessageSenderChat alloc] initWithChatId:chatId];
}

TDMessageSender *_Nullable TGStarsTransactionPartner(TDStarTransaction *transaction) {
	TDStarTransactionType *type = transaction.type;
	if ([type isKindOfClass:TDStarTransactionTypeAffiliateProgramCommission.class])
		return TGStarsChatSender(((TDStarTransactionTypeAffiliateProgramCommission *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypeBotInvoicePurchase.class])
		return TGStarsUserSender(((TDStarTransactionTypeBotInvoicePurchase *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeBotInvoiceSale.class])
		return TGStarsUserSender(((TDStarTransactionTypeBotInvoiceSale *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeBotPaidMediaPurchase.class])
		return TGStarsUserSender(((TDStarTransactionTypeBotPaidMediaPurchase *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeBotPaidMediaSale.class])
		return TGStarsUserSender(((TDStarTransactionTypeBotPaidMediaSale *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeBotSubscriptionPurchase.class])
		return TGStarsUserSender(((TDStarTransactionTypeBotSubscriptionPurchase *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeBotSubscriptionSale.class])
		return TGStarsUserSender(((TDStarTransactionTypeBotSubscriptionSale *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeBusinessBotTransferReceive.class])
		return TGStarsUserSender(((TDStarTransactionTypeBusinessBotTransferReceive *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeBusinessBotTransferSend.class])
		return TGStarsUserSender(((TDStarTransactionTypeBusinessBotTransferSend *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeChannelPaidMediaPurchase.class])
		return TGStarsChatSender(((TDStarTransactionTypeChannelPaidMediaPurchase *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypeChannelPaidMediaSale.class])
		return TGStarsUserSender(((TDStarTransactionTypeChannelPaidMediaSale *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeChannelPaidReactionReceive.class])
		return TGStarsUserSender(((TDStarTransactionTypeChannelPaidReactionReceive *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeChannelPaidReactionSend.class])
		return TGStarsChatSender(((TDStarTransactionTypeChannelPaidReactionSend *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypeChannelSubscriptionPurchase.class])
		return TGStarsChatSender(((TDStarTransactionTypeChannelSubscriptionPurchase *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypeChannelSubscriptionSale.class])
		return TGStarsUserSender(((TDStarTransactionTypeChannelSubscriptionSale *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeGiftAuctionBid.class])
		return ((TDStarTransactionTypeGiftAuctionBid *)type).ownerId;
	if ([type isKindOfClass:TDStarTransactionTypeGiftOriginalDetailsDrop.class])
		return ((TDStarTransactionTypeGiftOriginalDetailsDrop *)type).ownerId;
	if ([type isKindOfClass:TDStarTransactionTypeGiftPurchase.class])
		return ((TDStarTransactionTypeGiftPurchase *)type).ownerId;
	if ([type isKindOfClass:TDStarTransactionTypeGiftSale.class])
		return TGStarsUserSender(((TDStarTransactionTypeGiftSale *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeGiftTransfer.class])
		return ((TDStarTransactionTypeGiftTransfer *)type).ownerId;
	if ([type isKindOfClass:TDStarTransactionTypeGiftUpgrade.class])
		return TGStarsUserSender(((TDStarTransactionTypeGiftUpgrade *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeGiftUpgradePurchase.class])
		return ((TDStarTransactionTypeGiftUpgradePurchase *)type).ownerId;
	if ([type isKindOfClass:TDStarTransactionTypeGiveawayDeposit.class])
		return TGStarsChatSender(((TDStarTransactionTypeGiveawayDeposit *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypePaidGroupCallMessageReceive.class])
		return ((TDStarTransactionTypePaidGroupCallMessageReceive *)type).senderId;
	if ([type isKindOfClass:TDStarTransactionTypePaidGroupCallMessageSend.class])
		return TGStarsChatSender(((TDStarTransactionTypePaidGroupCallMessageSend *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypePaidGroupCallReactionReceive.class])
		return ((TDStarTransactionTypePaidGroupCallReactionReceive *)type).senderId;
	if ([type isKindOfClass:TDStarTransactionTypePaidGroupCallReactionSend.class])
		return TGStarsChatSender(((TDStarTransactionTypePaidGroupCallReactionSend *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypePaidMessageReceive.class])
		return ((TDStarTransactionTypePaidMessageReceive *)type).senderId;
	if ([type isKindOfClass:TDStarTransactionTypePaidMessageSend.class])
		return TGStarsChatSender(((TDStarTransactionTypePaidMessageSend *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypePremiumPurchase.class])
		return TGStarsUserSender(((TDStarTransactionTypePremiumPurchase *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeSuggestedPostPaymentReceive.class])
		return TGStarsUserSender(((TDStarTransactionTypeSuggestedPostPaymentReceive *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeSuggestedPostPaymentSend.class])
		return TGStarsChatSender(((TDStarTransactionTypeSuggestedPostPaymentSend *)type).chatId);
	if ([type isKindOfClass:TDStarTransactionTypeUpgradedGiftPurchase.class])
		return TGStarsUserSender(((TDStarTransactionTypeUpgradedGiftPurchase *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeUpgradedGiftSale.class])
		return TGStarsUserSender(((TDStarTransactionTypeUpgradedGiftSale *)type).userId);
	if ([type isKindOfClass:TDStarTransactionTypeUserDeposit.class])
		return TGStarsUserSender(((TDStarTransactionTypeUserDeposit *)type).userId);
	return nil;
}

static TDProductInfo *TGStarsTransactionProduct(TDStarTransaction *transaction) {
	TDStarTransactionType *type = transaction.type;
	if ([type isKindOfClass:TDStarTransactionTypeBotInvoicePurchase.class])
		return ((TDStarTransactionTypeBotInvoicePurchase *)type).productInfo;
	if ([type isKindOfClass:TDStarTransactionTypeBotInvoiceSale.class])
		return ((TDStarTransactionTypeBotInvoiceSale *)type).productInfo;
	if ([type isKindOfClass:TDStarTransactionTypeBotSubscriptionPurchase.class])
		return ((TDStarTransactionTypeBotSubscriptionPurchase *)type).productInfo;
	if ([type isKindOfClass:TDStarTransactionTypeBotSubscriptionSale.class])
		return ((TDStarTransactionTypeBotSubscriptionSale *)type).productInfo;
	return nil;
}

static TDUpgradedGift *TGStarsTransactionUpgradedGift(TDStarTransaction *transaction) {
	TDStarTransactionType *type = transaction.type;
	if ([type isKindOfClass:TDStarTransactionTypeGiftOriginalDetailsDrop.class])
		return ((TDStarTransactionTypeGiftOriginalDetailsDrop *)type).gift;
	if ([type isKindOfClass:TDStarTransactionTypeGiftPurchaseOffer.class])
		return ((TDStarTransactionTypeGiftPurchaseOffer *)type).gift;
	if ([type isKindOfClass:TDStarTransactionTypeGiftTransfer.class])
		return ((TDStarTransactionTypeGiftTransfer *)type).gift;
	if ([type isKindOfClass:TDStarTransactionTypeGiftUpgrade.class])
		return ((TDStarTransactionTypeGiftUpgrade *)type).gift;
	if ([type isKindOfClass:TDStarTransactionTypeUpgradedGiftPurchase.class])
		return ((TDStarTransactionTypeUpgradedGiftPurchase *)type).gift;
	if ([type isKindOfClass:TDStarTransactionTypeUpgradedGiftSale.class])
		return ((TDStarTransactionTypeUpgradedGiftSale *)type).gift;
	return nil;
}

NSString *_Nullable TGStarsTransactionProductTitle(TDStarTransaction *transaction) {
	TDProductInfo *product = TGStarsTransactionProduct(transaction);
	if (product)
		return product.title;
	return TGStarsTransactionUpgradedGift(transaction).title;
}

NSString *_Nullable TGStarsTransactionProductDescription(TDStarTransaction *transaction) {
	return TGStarsTransactionProduct(transaction).descriptionValue.text;
}

TDRevenueWithdrawalState *_Nullable TGStarsTransactionWithdrawalState(TDStarTransaction *transaction) {
	TDStarTransactionType *type = transaction.type;
	return [type isKindOfClass:TDStarTransactionTypeFragmentWithdrawal.class] ? ((TDStarTransactionTypeFragmentWithdrawal *)type).withdrawalState : nil;
}
