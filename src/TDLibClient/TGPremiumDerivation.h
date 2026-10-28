#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

double TGPremiumBoostProgress(double currentLevelBoostCount, double nextLevelBoostCount, double boostCount);
BOOL TGPremiumBoostSlotIsReassignable(int64_t currentlyBoostedChatId, int64_t cooldownUntilDate, NSTimeInterval now);

NS_ASSUME_NONNULL_END
