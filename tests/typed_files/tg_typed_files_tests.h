#ifndef TG_HOST_TESTS_TYPED_FILES_TESTS_H
#define TG_HOST_TESTS_TYPED_FILES_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGTypedFilesTestDecodesLocalStateOfAFile(void);
TGTestOutcome TGTypedFilesTestInfoKeepsThePathOfTheDecodedFile(void);
TGTestOutcome TGTypedFilesTestDecodesFileTypeByName(void);

#endif
