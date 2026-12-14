#ifndef TG_HOST_TESTS_STORY_ROW_TESTS_H
#define TG_HOST_TESTS_STORY_ROW_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGStoryRowTestKeepsIdentityAndDate(void);
TGTestOutcome TGStoryRowTestKindFollowsContent(void);
TGTestOutcome TGStoryRowTestDropsStoriesWithoutId(void);
TGTestOutcome TGStoryRowTestKeepsAlbumPermission(void);
TGTestOutcome TGStoryRowTestPrivacyUserIdLists(void);

#endif
