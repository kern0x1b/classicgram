#ifndef TG_HOST_TESTS_CHAT_LAYOUT_HOT_PATH_TESTS_H
#define TG_HOST_TESTS_CHAT_LAYOUT_HOT_PATH_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGChatLayoutHotPathTestCachedResultsMatchUncached(void);
TGTestOutcome TGChatLayoutHotPathTestRepeatedCallsCostLess(void);

#endif
