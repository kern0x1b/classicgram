#import "tg_perf_slow_tests.h"
#import "TGPerfSlow.h"
#import "TGPerfLogging.h"

TGTestOutcome TGPerfSlowTestThreshold(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualDouble(&outcome, TGPerfSlowThreshold, 0.020, 0.000001,
		"the slow-section threshold must be 20 ms");
	TGTestExpectTrue(&outcome, !TGPerfSlowShouldReport(0.019),
		"19 ms must stay below the threshold");
	TGTestExpectTrue(&outcome, TGPerfSlowShouldReport(0.020),
		"20 ms must reach the threshold");
	TGTestExpectTrue(&outcome, TGPerfSlowShouldReport(0.100),
		"100 ms must be reported");
	return outcome;
}

TGTestOutcome TGPerfSlowTestDisabledModeHasNoCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	BOOL previous = TGPerfLogging();
	TGSetPerfLogging(NO);
	TGPerfSlowReset();
	NSTimeInterval disabled = TGPerfSlowBegin();
	TGTestExpectEqualDouble(&outcome, disabled, 0.0, 0.0,
		"disabled begin must return zero without reading the clock");
	TGPerfSlowFinish(@"disabled", disabled);
	TGTestExpectEqualInteger(&outcome, TGPerfSlowCounts().count, 0,
		"a disabled section must leave no counter behind");
	TGSetPerfLogging(YES);
	NSTimeInterval enabled = TGPerfSlowBegin();
	TGTestExpectTrue(&outcome, enabled > 0,
		"enabled begin must read the clock");
	TGSetPerfLogging(previous);
	TGPerfSlowReset();
	return outcome;
}

TGTestOutcome TGPerfSlowTestBatchSummary(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *counts = @{@"a": @(1), @"b": @(7), @"c": @(3), @"d": @(2), @"e": @(2), @"f": @(1)};
	TGTestExpectTrue(&outcome, [TGPerfSlowBatchSummary(counts) isEqualToString:@"b=7,c=3,d=2,e=2,a=1"],
		"the summary names the five busiest update types, ties by name");
	TGTestExpectTrue(&outcome, [TGPerfSlowBatchSummary(@{}) isEqualToString:@""],
		"an empty batch has an empty summary");
	TGTestExpectTrue(&outcome, [TGPerfSlowBatchSummary(nil) isEqualToString:@""],
		"a missing table has an empty summary");
	return outcome;
}

TGTestOutcome TGPerfSlowTestCountsAndTopFive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	BOOL previous = TGPerfLogging();
	TGSetPerfLogging(YES);
	TGPerfSlowReset();
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	TGPerfSlowEnd(@"updateFile", now - 0.050);
	TGPerfSlowEnd(@"updateFile", now - 0.030);
	TGPerfSlowEnd(@"refreshScreen", now - 0.025);
	NSDictionary *counts = TGPerfSlowCounts();
	TGTestExpectEqualInteger(&outcome, counts.count, 2,
		"each slow label gets one counter");
	TGTestExpectEqualInteger(&outcome, [counts[@"updateFile"] unsignedIntegerValue], 2,
		"repeated slow sections accumulate under one label");
	NSArray *top = TGPerfSlowTop(@{@"a": @(5), @"b": @(3), @"c": @(3), @"d": @(2), @"e": @(1), @"f": @(1)}, 5);
	TGTestExpectEqualInteger(&outcome, top.count, 5,
		"top must be limited to five labels");
	TGTestExpectTrue(&outcome, [top[0] isEqualToString:@"a"],
		"the most frequent label comes first");
	TGTestExpectTrue(&outcome, [top[1] isEqualToString:@"b"] && [top[2] isEqualToString:@"c"],
		"equal counts are ordered by label");
	TGSetPerfLogging(previous);
	TGPerfSlowReset();
	return outcome;
}
