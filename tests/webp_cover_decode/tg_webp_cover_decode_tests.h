#ifndef TG_HOST_TESTS_WEBP_COVER_DECODE_TESTS_H
#define TG_HOST_TESTS_WEBP_COVER_DECODE_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGWebPCoverDecodeTestMainThreadCostBeforeAndAfter(void);
TGTestOutcome TGWebPCoverDecodeTestResultMatchesOldPath(void);
TGTestOutcome TGWebPCoverDecodeTestDeliversInOrderAndHandlesMissingFile(void);

#endif
