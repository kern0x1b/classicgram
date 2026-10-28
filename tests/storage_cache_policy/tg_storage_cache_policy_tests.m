#import "tg_storage_cache_policy_tests.h"
#import "../../src/Utilities/TGStorageCachePolicy.h"
#import "../../src/TDLibClient/TGStorageCachePolicyLimits.h"

TGTestOutcome TGStorageCachePolicyModelTestStoredValueRoundTrips(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	long long fiveGigabytes = 5LL * 1024 * 1024 * 1024;
	NSInteger sevenDays = 7 * 24 * 60 * 60;
	TGStorageCachePolicy *policy = [TGStorageCachePolicy policyWithMaxBytes:fiveGigabytes
																 ttlSeconds:sevenDays
															excludedChatIds:@[ @(-100123), @42 ]];
	TGStorageCachePolicy *decoded = [TGStorageCachePolicy policyFromStoredValue:[policy storedValue]];

	TGTestExpectEqualLongLong(&outcome, decoded.maxBytes, fiveGigabytes,
			"the size cap must survive a trip through the defaults dictionary");
	TGTestExpectEqualInteger(&outcome, decoded.ttlSeconds, sevenDays,
			"the TTL must survive a trip through the defaults dictionary");
	TGTestExpectEqualInteger(&outcome, decoded.excludedChatIds.count, 2,
			"every excluded chat must survive a trip through the defaults dictionary");
	TGTestExpectTrue(&outcome, [decoded.excludedChatIds[0] longLongValue] == -100123,
			"a negative supergroup identifier must keep its sign");
	TGTestExpectTrue(&outcome, [decoded.excludedChatIds[1] longLongValue] == 42,
			"the order of excluded chats must be kept");

	return outcome;
}

TGTestOutcome TGStorageCachePolicyModelTestMissingStoredValueIsUnlimited(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageCachePolicy *policy = [TGStorageCachePolicy policyFromStoredValue:nil];

	TGTestExpectEqualLongLong(&outcome, policy.maxBytes, -1,
			"a policy that was never saved must read as no size cap");
	TGTestExpectEqualInteger(&outcome, policy.ttlSeconds, -1,
			"a policy that was never saved must read as Forever");
	TGTestExpectEqualInteger(&outcome, policy.excludedChatIds.count, 0,
			"a policy that was never saved must exclude no chats");

	return outcome;
}

TGTestOutcome TGStorageCachePolicyModelTestMissingSizeIsUnlimitedNotZero(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageCachePolicy *policy = [TGStorageCachePolicy policyFromStoredValue:@{
		@"ttlSeconds" : @(86400),
		@"excludedChatIds" : @[],
	}];

	TGTestExpectEqualLongLong(&outcome, policy.maxBytes, -1,
			"a stored policy without a size must read as no size cap, not as zero bytes, "
			"because zero means clear everything");
	TGTestExpectEqualInteger(&outcome, policy.ttlSeconds, -1,
			"a stored policy without a size must not keep a partial TTL");

	return outcome;
}

TGTestOutcome TGStorageCachePolicyModelTestMissingExcludedListIsUnlimited(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	long long oneGigabyte = 1024LL * 1024 * 1024;
	TGStorageCachePolicy *policy = [TGStorageCachePolicy policyFromStoredValue:@{
		@"maxBytes" : @(oneGigabyte),
		@"ttlSeconds" : @(86400),
	}];

	TGTestExpectEqualLongLong(&outcome, policy.maxBytes, -1,
			"a stored policy without its excluded list is not a complete policy, so it must read as unlimited");
	TGTestExpectEqualInteger(&outcome, policy.ttlSeconds, -1,
			"a stored policy without its excluded list must not keep a partial size or TTL");
	TGTestExpectEqualInteger(&outcome, policy.excludedChatIds.count, 0,
			"an unlimited policy must exclude no chats");

	return outcome;
}

TGTestOutcome TGStorageCachePolicyModelTestZeroBytesIsARealCap(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageCachePolicy *policy = [TGStorageCachePolicy policyWithMaxBytes:0
																 ttlSeconds:-1
															excludedChatIds:@[]];
	TGStorageCachePolicy *decoded = [TGStorageCachePolicy policyFromStoredValue:[policy storedValue]];

	TGTestExpectEqualLongLong(&outcome, decoded.maxBytes, 0,
			"a zero size cap must be stored as zero, not as the unlimited sentinel");

	TGStorageCachePolicyEffectiveLimits limits = TGStorageCachePolicyEffectiveLimitsForPolicy(decoded.maxBytes,
			decoded.ttlSeconds);
	TGTestExpectTrue(&outcome, limits.shouldRun,
			"a zero size cap is a real limit, so the daily job must still run");
	TGTestExpectEqualLongLong(&outcome, limits.effectiveMaxBytes, 0,
			"the zero size cap must reach TDLib unchanged");

	return outcome;
}

TGTestOutcome TGStorageCachePolicyModelTestUnlimitedPolicySkipsTheDailyJob(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageCachePolicy *policy = [TGStorageCachePolicy unlimited];
	TGStorageCachePolicyEffectiveLimits limits = TGStorageCachePolicyEffectiveLimitsForPolicy(policy.maxBytes,
			policy.ttlSeconds);

	TGTestExpectTrue(&outcome, !limits.shouldRun,
			"the unlimited policy must not call optimizeStorage at all");

	return outcome;
}
