#import <Foundation/Foundation.h>

@class TDPremiumFeature;
@class TDBusinessFeature;
@class TDPremiumLimitType;
@class TDGiveawayPrize;

NS_ASSUME_NONNULL_BEGIN

double TGPremiumBoostProgress(double currentLevelBoostCount, double nextLevelBoostCount, double boostCount);
BOOL TGPremiumBoostSlotIsReassignable(int64_t currentlyBoostedChatId, int64_t cooldownUntilDate, NSTimeInterval now);

NSString *TGPremiumTag(NSString *_Nullable type, NSString *_Nullable prefix);
NSString *_Nullable TGPremiumFullType(NSString *_Nullable tag, NSString *prefix);

BOOL TGPremiumFeatureSupported(TDPremiumFeature *_Nullable feature);
NSString *TGPremiumFeatureTitle(TDPremiumFeature *_Nullable feature);
NSString *TGPremiumFeatureSubtitle(TDPremiumFeature *_Nullable feature);
NSString *TGPremiumBusinessTitle(TDBusinessFeature *_Nullable feature);
NSString *TGPremiumBusinessSubtitle(TDBusinessFeature *_Nullable feature);
NSString *TGPremiumLimitTitle(TDPremiumLimitType *_Nullable type);

int32_t TGPremiumPrizeMonths(TDGiveawayPrize *_Nullable prize);
int64_t TGPremiumPrizeStars(TDGiveawayPrize *_Nullable prize);

NS_ASSUME_NONNULL_END
