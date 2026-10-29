#ifndef TG_HOST_TESTS_MESSAGE_PRESENTATION_TESTS_H
#define TG_HOST_TESTS_MESSAGE_PRESENTATION_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGMessagePresentationTestUpdateNewMessageHasATypedMessage(void);
TGTestOutcome TGMessagePresentationTestMessageWithoutTypeIsNotTyped(void);

#endif
