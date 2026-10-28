#ifndef TG_HOST_TESTS_BOT_DERIVATION_TESTS_H
#define TG_HOST_TESTS_BOT_DERIVATION_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGBotDerivationTestBotInfo(void);
TGTestOutcome TGBotDerivationTestAdminRights(void);
TGTestOutcome TGBotDerivationTestStartLinkInfo(void);
TGTestOutcome TGBotDerivationTestInlineResults(void);
TGTestOutcome TGBotDerivationTestVerification(void);
TGTestOutcome TGBotDerivationTestUserSummary(void);
TGTestOutcome TGBotDerivationTestCallbackAnswer(void);

#endif
