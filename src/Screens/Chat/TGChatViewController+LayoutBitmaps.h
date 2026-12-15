#import "TGChatViewControllerInternal.h"

@class TGBubbleCellBase;
@class TGPhotoBubbleCell;
@class TGMapBubbleCell;
@class TGStickerBubbleCell;
@class TGServiceRowCell;
@class TGFileBubbleCell;
@class TGVideoNoteBubbleCell;
@class TGVoiceBubbleCell;
@class TGAlbumBubbleCell;
@class TGMessageRowCell;

@interface TGChatViewController (LayoutBitmaps)
- (void)tg_configureBaseBitmapsForCell:(TGBubbleCellBase *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureLinkPreviewBitmapsForCell:(TGBubbleCellBase *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureQuoteBitmapForCell:(TGBubbleCellBase *)cell message:(TGMessagePresentation *)m;
- (void)tg_configurePhotoBitmapsForCell:(TGPhotoBubbleCell *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureMapBitmapsForCell:(TGMapBubbleCell *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureStickerBitmapsForCell:(TGStickerBubbleCell *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureServiceBitmapsForCell:(TGServiceRowCell *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureFileBitmapsForCell:(TGFileBubbleCell *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureVideoNoteBitmapsForCell:(TGVideoNoteBubbleCell *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureVoiceBitmapsForCell:(TGVoiceBubbleCell *)cell message:(TGMessagePresentation *)m;
- (void)tg_configureAlbumBitmapsForCell:(TGAlbumBubbleCell *)cell atRow:(NSInteger)row;
- (void)configureBitmapsForCell:(TGMessageRowCell *)cell atRow:(NSInteger)row;

@end
