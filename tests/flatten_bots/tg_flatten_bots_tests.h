#ifndef TG_HOST_TESTS_FLATTEN_BOTS_TESTS_H
#define TG_HOST_TESTS_FLATTEN_BOTS_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGFlattenBotsTestMarkupComposesFromRealisticPayload(void);
TGTestOutcome TGFlattenBotsTestMarkupReturnsNilForNonDictionaryOrMissingKeys(void);

#endif
