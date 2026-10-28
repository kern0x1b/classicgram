#import "TGPremiumDerivation.h"

double TGPremiumBoostProgress(double currentLevelBoostCount, double nextLevelBoostCount, double boostCount) {
	double progress = 1.0;
	if (nextLevelBoostCount > currentLevelBoostCount)
		progress = (boostCount - currentLevelBoostCount) / (nextLevelBoostCount - currentLevelBoostCount);
	if (progress < 0.0)
		progress = 0.0;
	if (progress > 1.0)
		progress = 1.0;
	return progress;
}

BOOL TGPremiumBoostSlotIsReassignable(int64_t currentlyBoostedChatId, int64_t cooldownUntilDate, NSTimeInterval now) {
	return currentlyBoostedChatId != 0 && (NSTimeInterval)cooldownUntilDate <= now;
}
