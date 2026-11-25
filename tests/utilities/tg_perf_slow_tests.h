#ifndef TG_HOST_TESTS_PERF_SLOW_TESTS_H
#define TG_HOST_TESTS_PERF_SLOW_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGPerfSlowTestThreshold(void);
TGTestOutcome TGPerfSlowTestDisabledModeHasNoCost(void);
TGTestOutcome TGPerfSlowTestCountsAndTopFive(void);
TGTestOutcome TGPerfSlowTestBatchSummary(void);

#endif
