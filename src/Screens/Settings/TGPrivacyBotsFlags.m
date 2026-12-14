#import "TGPrivacyBotsFlags.h"

void TGPrivacyEffectiveBotsFlags(TGPrivacyBaseValue value, BOOL allowBots, BOOL restrictBots,
	BOOL *effectiveAllowBots, BOOL *effectiveRestrictBots) {
	BOOL baseIsEverybody = value == TGPrivacyBaseValueEverybody;
	if (effectiveAllowBots)
		*effectiveAllowBots = baseIsEverybody ? NO : allowBots;
	if (effectiveRestrictBots)
		*effectiveRestrictBots = baseIsEverybody ? restrictBots : NO;
}
