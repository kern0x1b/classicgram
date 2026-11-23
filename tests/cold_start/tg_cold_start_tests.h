#ifndef TG_HOST_TESTS_COLD_START_TESTS_H
#define TG_HOST_TESTS_COLD_START_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGColdStartTestSnapshotParseCost(void);
TGTestOutcome TGColdStartTestWidthsPlistCost(void);
TGTestOutcome TGColdStartTestWidthVerificationCost(void);
TGTestOutcome TGColdStartTestFoldersPlistCost(void);

#endif
