#ifndef TG_HOST_TESTS_STORY_FORWARD_TESTS_H
#define TG_HOST_TESTS_STORY_FORWARD_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGStoryForwardTestKeepsMessageForward(void);
TGTestOutcome TGStoryForwardTestKeepsStoryForward(void);
TGTestOutcome TGStoryForwardTestDropsEmptyForwards(void);

#endif
