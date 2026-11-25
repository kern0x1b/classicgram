#ifndef TG_HOST_TESTS_IMAGE_STAGING_TESTS_H
#define TG_HOST_TESTS_IMAGE_STAGING_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGImageStagingTestEncodesAndWritesOffTheMainThread(void);
TGTestOutcome TGImageStagingTestFailedEncodeReportsNoPath(void);
TGTestOutcome TGImageStagingTestCompletionsKeepRequestOrder(void);

#endif
