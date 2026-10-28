#ifndef TG_HOST_TESTS_TDLIB_COPY_TESTS_H
#define TG_HOST_TESTS_TDLIB_COPY_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGTDLibCopyTestWithScalarKeepsEveryOtherProperty(void);
TGTestOutcome TGTDLibCopyTestWithObjectReplacesOnlyThatProperty(void);
TGTestOutcome TGTDLibCopyTestWithBoolAndStringLeaveTheOriginalUnchanged(void);

#endif
