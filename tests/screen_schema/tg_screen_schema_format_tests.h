#ifndef TG_HOST_TESTS_SCREEN_SCHEMA_FORMAT_TESTS_H
#define TG_HOST_TESTS_SCREEN_SCHEMA_FORMAT_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGScreenSchemaFormatTestDateMissing(void);
TGTestOutcome TGScreenSchemaFormatTestDateShown(void);
TGTestOutcome TGScreenSchemaFormatTestRelativeMissing(void);
TGTestOutcome TGScreenSchemaFormatTestRelativeSpans(void);
TGTestOutcome TGScreenSchemaFormatTestRelativeNow(void);

#endif
