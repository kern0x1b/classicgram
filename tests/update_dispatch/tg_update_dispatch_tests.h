#ifndef TG_HOST_TESTS_UPDATE_DISPATCH_TESTS_H
#define TG_HOST_TESTS_UPDATE_DISPATCH_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGUpdateDispatchEveryConsumedKindIsFaultFreeAndDispatches(void);
TGTestOutcome TGUpdateDispatchAnimatedEmojiWithoutStickerReportsFaultAndPostsNothing(void);

#endif
