#ifndef TG_HOST_TESTS_STORY_ALBUM_TESTS_H
#define TG_HOST_TESTS_STORY_ALBUM_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGStoryAlbumTestKeepsIdAndName(void);
TGTestOutcome TGStoryAlbumTestDropsAlbumsWithoutId(void);

#endif
