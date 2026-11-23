#ifndef TG_HOST_TESTS_BOT_DERIVATION_TESTS_H
#define TG_HOST_TESTS_BOT_DERIVATION_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGBotDerivationTestCommands(void);
TGTestOutcome TGBotDerivationTestAdminRights(void);
TGTestOutcome TGBotDerivationTestStartLink(void);
TGTestOutcome TGBotDerivationTestInlineResults(void);
TGTestOutcome TGBotDerivationTestVerificationTargets(void);
TGTestOutcome TGBotDerivationTestUserSummary(void);
TGTestOutcome TGBotDerivationTestFailures(void);

#endif
