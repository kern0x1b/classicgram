#ifndef TG_HOST_TESTS_DEBUG_SCHEME_TESTS_H
#define TG_HOST_TESTS_DEBUG_SCHEME_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGDebugSchemeTestPicksTheSchemeOfTheHarnessEntry(void);
TGTestOutcome TGDebugSchemeTestFirstSchemeOfTheEntryWins(void);
TGTestOutcome TGDebugSchemeTestNoHarnessEntryGivesNil(void);
TGTestOutcome TGDebugSchemeTestMissingOrEmptyTypesGiveNil(void);
TGTestOutcome TGDebugSchemeTestEntryWithoutSchemesGivesNil(void);

#endif
