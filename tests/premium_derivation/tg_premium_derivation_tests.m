#import "tg_premium_derivation_tests.h"
#import "../../src/TDLibClient/TGPremiumDerivation.h"

TGTestOutcome TGPremiumDerivationTestBoostProgress(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualDouble(&outcome, TGPremiumBoostProgress(10, 20, 5), 0.0, 0.0001,
			"a boost count below the current level reads as no progress");
	TGTestExpectEqualDouble(&outcome, TGPremiumBoostProgress(10, 20, 25), 1.0, 0.0001,
			"a boost count past the next level reads as full progress");
	TGTestExpectEqualDouble(&outcome, TGPremiumBoostProgress(10, 20, 15), 0.5, 0.0001,
			"a boost count halfway between the two levels reads as half progress");
	TGTestExpectEqualDouble(&outcome, TGPremiumBoostProgress(10, 10, 3), 1.0, 0.0001,
			"a next level that is not above the current one reads as full progress");

	return outcome;
}

TGTestOutcome TGPremiumDerivationTestBoostSlotReassignable(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGPremiumBoostSlotIsReassignable(0, 0, 100),
			"a boost slot that boosts no chat is not offered for reassignment");
	TGTestExpectTrue(&outcome, !TGPremiumBoostSlotIsReassignable(5, 200, 100),
			"a boost slot still in its cooldown is not reassignable");
	TGTestExpectTrue(&outcome, TGPremiumBoostSlotIsReassignable(5, 100, 100),
			"a boost slot whose cooldown ends now is reassignable");
	TGTestExpectTrue(&outcome, TGPremiumBoostSlotIsReassignable(5, 50, 100),
			"a boost slot whose cooldown ended earlier is reassignable");

	return outcome;
}
