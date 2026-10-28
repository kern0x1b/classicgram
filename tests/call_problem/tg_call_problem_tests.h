#ifndef TG_HOST_TESTS_CALL_PROBLEM_TESTS_H
#define TG_HOST_TESTS_CALL_PROBLEM_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGCallProblemTestEveryNameMapsToItsKind(void);
TGTestOutcome TGCallProblemTestUnknownAndNilNamesGiveNoProblem(void);
TGTestOutcome TGCallProblemTestWrittenJSONCarriesTheTDLibType(void);

#endif
