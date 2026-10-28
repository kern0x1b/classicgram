#ifndef TG_HOST_TESTS_SECRET_CHAT_DERIVATION_TESTS_H
#define TG_HOST_TESTS_SECRET_CHAT_DERIVATION_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGSecretChatDerivationTestStateNames(void);
TGTestOutcome TGSecretChatDerivationTestSecretIdForType(void);
TGTestOutcome TGSecretChatDerivationTestStatusForState(void);
TGTestOutcome TGSecretChatDerivationTestInfoFromSecretChat(void);
TGTestOutcome TGSecretChatDerivationTestKeyGridCells(void);

#endif
