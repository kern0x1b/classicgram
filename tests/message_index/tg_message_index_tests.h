#ifndef TG_HOST_TESTS_MESSAGE_INDEX_TESTS_H
#define TG_HOST_TESTS_MESSAGE_INDEX_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGMessageIndexTestExistingIdIsFound(void);
TGTestOutcome TGMessageIndexTestNewIdIsNotFound(void);
TGTestOutcome TGMessageIndexTestEmptyArrayIsNotFound(void);

#endif
