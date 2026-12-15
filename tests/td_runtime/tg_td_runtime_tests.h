#ifndef TG_HOST_TESTS_TD_RUNTIME_TESTS_H
#define TG_HOST_TESTS_TD_RUNTIME_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGTDRuntimeTestConcreteInitNamesItsType(void);
TGTestOutcome TGTDRuntimeTestConcreteInitEncodesTypeInJSON(void);
TGTestOutcome TGTDRuntimeTestAbstractInitHasNoType(void);

#endif
