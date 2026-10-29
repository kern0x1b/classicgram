#ifndef TG_HOST_TESTS_GIFS_TESTS_H
#define TG_HOST_TESTS_GIFS_TESTS_H

#import "../support/tg_test.h"

TGTestOutcome TGGifsTestWebmPreviewIsSuppressed(void);
TGTestOutcome TGGifsTestTgsPreviewIsSuppressed(void);
TGTestOutcome TGGifsTestMpeg4PreviewKeepsFileAndReportsVideo(void);
TGTestOutcome TGGifsTestMissingThumbnailHasNoPreview(void);
TGTestOutcome TGGifsTestMinithumbnailDecodesBase64Data(void);

#endif
