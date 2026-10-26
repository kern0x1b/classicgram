#ifndef TG_HOST_TESTS_SCREEN_SCHEMA_DIFF_TESTS_H
#define TG_HOST_TESTS_SCREEN_SCHEMA_DIFF_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGScreenSchemaDiffTestInsertsAndDeletes(void);
TGTestOutcome TGScreenSchemaDiffTestChangesKeepRows(void);
TGTestOutcome TGScreenSchemaDiffTestRefusesStructure(void);

#endif
