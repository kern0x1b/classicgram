#ifndef TG_HOST_TESTS_PUSH_TEXT_TESTS_H
#define TG_HOST_TESTS_PUSH_TEXT_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGPushTextTestKindsThatReadAsANewMessage(void);
TGTestOutcome TGPushTextTestPinnedTextQuotesTheText(void);
TGTestOutcome TGPushTextTestForumTopicIdFromNotification(void);
TGTestOutcome TGPushTextTestForumTopicIdIsZeroForOtherTopicsAndNotifications(void);

#endif
