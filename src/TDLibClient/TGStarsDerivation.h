#import <Foundation/Foundation.h>

@class TDGift;
@class TDGiftSettings;
@class TDGiftUpgradePreview;
@class TDReceivedGift;
@class TDMessageSender;
@class TDRevenueWithdrawalState;
@class TDStarSubscription;
@class TDStarTransaction;
@class TDUpgradedGift;

NS_ASSUME_NONNULL_BEGIN

long long TGStarsUpgradeStarCountForPreview(TDGiftUpgradePreview *preview);
TDUpgradedGift *_Nullable TGStarsReceivedUpgradedGift(TDReceivedGift *received);
TDGift *_Nullable TGStarsReceivedRegularGift(TDReceivedGift *received);

typedef NS_ENUM(NSInteger, TGStarsGiftSetting) {
	TGStarsGiftSettingShowButton,
	TGStarsGiftSettingUnlimited,
	TGStarsGiftSettingLimited,
	TGStarsGiftSettingUpgraded,
	TGStarsGiftSettingFromChannels,
	TGStarsGiftSettingPremiumSubscription,
};

BOOL TGStarsGiftSettingIsOn(TDGiftSettings *settings, TGStarsGiftSetting setting);
TDGiftSettings *TGStarsGiftSettingsByChanging(TDGiftSettings *settings, TGStarsGiftSetting setting, BOOL on);

BOOL TGStarsSubscriptionIsBot(TDStarSubscription *subscription);
NSString *_Nullable TGStarsSubscriptionBotTitle(TDStarSubscription *subscription);
BOOL TGStarsSubscriptionCanReuse(TDStarSubscription *subscription);

NSString *TGStarsTransactionTypeName(TDStarTransaction *transaction);
TDMessageSender *_Nullable TGStarsTransactionPartner(TDStarTransaction *transaction);
NSString *_Nullable TGStarsTransactionProductTitle(TDStarTransaction *transaction);
NSString *_Nullable TGStarsTransactionProductDescription(TDStarTransaction *transaction);
TDRevenueWithdrawalState *_Nullable TGStarsTransactionWithdrawalState(TDStarTransaction *transaction);

NS_ASSUME_NONNULL_END
