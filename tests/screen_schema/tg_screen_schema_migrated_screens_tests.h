#ifndef TG_HOST_TESTS_SCREEN_SCHEMA_MIGRATED_SCREENS_TESTS_H
#define TG_HOST_TESTS_SCREEN_SCHEMA_MIGRATED_SCREENS_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGScreenSchemaChatLinksTestScreen(void);
TGTestOutcome TGScreenSchemaChatLinksTestRemoveAndLimit(void);
TGTestOutcome TGScreenSchemaSeenByTestRows(void);
TGTestOutcome TGScreenSchemaLinkJoinsTestHeader(void);
TGTestOutcome TGScreenSchemaBotSearchTestStates(void);
TGTestOutcome TGScreenSchemaStoryMessagePickerTestRows(void);

#endif
