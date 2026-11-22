#import "tg_main_thread_watchdog_tests.h"
#import "TGMainThreadWatchdog.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGMainThreadWatchdogTestReportsOnlyAfterThreshold(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSTimeInterval threshold = TGMainThreadWatchdogThreshold;
	TGTestExpectTrue(&outcome, !TGMainThreadWatchdogShouldReport(100.0, 0.0, threshold),
		"a thread that has never pinged must not be reported as stalled");
	TGTestExpectTrue(&outcome, !TGMainThreadWatchdogShouldReport(100.10, 100.0, threshold),
		"a 100 ms gap must stay below the 250 ms threshold");
	TGTestExpectTrue(&outcome, !TGMainThreadWatchdogShouldReport(100.25, 100.0, threshold),
		"a gap exactly at the threshold must not be reported");
	TGTestExpectTrue(&outcome, TGMainThreadWatchdogShouldReport(100.251, 100.0, threshold),
		"a gap just past the threshold must be reported");
	TGTestExpectTrue(&outcome, TGMainThreadWatchdogShouldReport(101.0, 100.0, threshold),
		"a long main-thread block must be reported");
	TGTestExpectTrue(&outcome, !TGMainThreadWatchdogShouldReport(100.10, 100.0, 0.5),
		"the threshold must be the one passed in, not a fixed constant");
	TGTestExpectTrue(&outcome, TGMainThreadWatchdogShouldReport(100.10, 100.0, 0.05),
		"a smaller passed threshold must report the same gap");
	return outcome;
}
