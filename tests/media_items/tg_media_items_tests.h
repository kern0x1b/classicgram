#ifndef TG_HOST_TESTS_MEDIA_ITEMS_TESTS_H
#define TG_HOST_TESTS_MEDIA_ITEMS_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGMediaItemsTestRawMessageBuildsTypedItem(void);
TGTestOutcome TGMediaItemsTestTypedCarrierBuildsTypedItem(void);
TGTestOutcome TGMediaItemsTestRawCarrierIsConverted(void);

#endif
