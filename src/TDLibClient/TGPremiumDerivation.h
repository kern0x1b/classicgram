#import <Foundation/Foundation.h>

@class TDPremiumFeature;
@class TDBusinessFeature;
@class TDPremiumLimit;

NS_ASSUME_NONNULL_BEGIN

double TGPremiumBoostProgress(double currentLevelBoostCount, double nextLevelBoostCount, double boostCount);
BOOL TGPremiumBoostSlotIsReassignable(int64_t currentlyBoostedChatId, int64_t cooldownUntilDate, NSTimeInterval now);

NSString *TGPremiumHumanize(NSString *_Nullable tag);
NSString *TGPremiumTag(NSString *_Nullable type, NSString *_Nullable prefix);
NSString *_Nullable TGPremiumFullType(NSString *_Nullable tag, NSString *prefix);
BOOL TGPremiumFeatureSupported(NSString *_Nullable tag);
NSString *TGPremiumFeatureTitle(NSString *_Nullable tag);
NSString *TGPremiumBusinessTitle(NSString *_Nullable tag);
NSString *TGPremiumLimitTitle(NSString *_Nullable tag);
NSString *TGPremiumFeatureSubtitle(NSString *_Nullable tag);
NSString *TGPremiumBusinessSubtitle(NSString *_Nullable tag);

NSString *TGPremiumFeatureTag(TDPremiumFeature *_Nullable feature);
NSString *TGPremiumBusinessFeatureTag(TDBusinessFeature *_Nullable feature);
NSString *TGPremiumLimitTag(TDPremiumLimit *_Nullable limit);

NS_ASSUME_NONNULL_END
