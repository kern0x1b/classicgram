#ifndef TG_HOST_TESTS_RENDER_CACHE_TESTS_H
#define TG_HOST_TESTS_RENDER_CACHE_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGRenderCacheTestCachedBytesMatchDirectBytes(void);
TGTestOutcome TGRenderCacheTestRepeatedRenderCostsMoreThanLookup(void);

#endif
