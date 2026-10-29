#import "tg_star_balance_derivation_tests.h"
#import "../../src/TDLibClient/TGStarBalanceDerivation.h"

TGTestOutcome TGStarBalanceTestWhatTheAmountCarries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	long long stars = -1;
	int32_t nanos = -1;
	NSDictionary *amount = @{@"@type" : @"starAmount", @"star_count" : @1250, @"nanostar_count" : @500000000};
	TGTestExpectTrue(&outcome, TGStarBalanceFromAmount(amount, &stars, &nanos),
		"a well-formed star amount is read");
	TGTestExpectEqualLongLong(&outcome, stars, 1250, "the star count is the balance");
	TGTestExpectEqualInteger(&outcome, nanos, 500000000, "the nanostar count comes with it");

	long long empty = -1;
	int32_t emptyNanos = -1;
	NSDictionary *zero = @{@"@type" : @"starAmount"};
	TGTestExpectTrue(&outcome, TGStarBalanceFromAmount(zero, &empty, &emptyNanos),
		"an amount that omits its counts is read as TDLib defines them");
	TGTestExpectEqualLongLong(&outcome, empty, 0, "an omitted star count is zero");
	TGTestExpectEqualInteger(&outcome, emptyNanos, 0, "an omitted nanostar count is zero");

	return outcome;
}

TGTestOutcome TGStarBalanceTestWhatAMalformedAmountDoes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	long long stars = -1;
	int32_t nanos = -1;
	NSDictionary *countAsText = @{@"@type" : @"starAmount", @"star_count" : @"1250"};
	TGTestExpectTrue(&outcome, !TGStarBalanceFromAmount(countAsText, &stars, &nanos),
		"a star count sent as text is refused, not read as a number");
	TGTestExpectEqualLongLong(&outcome, stars, -1, "a refused amount leaves the balance untouched");

	NSDictionary *wrongType = @{@"@type" : @"starSubscription"};
	TGTestExpectTrue(&outcome, !TGStarBalanceFromAmount(wrongType, &stars, &nanos),
		"an object of another type is refused");
	TGTestExpectTrue(&outcome, !TGStarBalanceFromAmount(nil, &stars, &nanos),
		"no amount at all is refused");

	return outcome;
}
