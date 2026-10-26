#ifndef TG_HOST_TESTS_SCREEN_SCHEMA_TEXT_TESTS_H
#define TG_HOST_TESTS_SCREEN_SCHEMA_TEXT_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGScreenSchemaTextTestRow(void);
TGTestOutcome TGScreenSchemaTextTestChangesWhenTextChanges(void);
TGTestOutcome TGScreenSchemaTextTestChainingFlags(void);
TGTestOutcome TGScreenSchemaTextTestChangesWhenChainingChanges(void);

#endif
