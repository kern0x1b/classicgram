#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MissingPreviews)
- (NSArray *)chipsFor:(TGMessagePresentation *)m;
- (CGSize)previewSizeFor:(TGMessagePresentation *)m;
- (CGSize)chipsRowSizeFor:(TGMessagePresentation *)m;
- (TGLinkPreviewPresentation *)previewFor:(TGMessagePresentation *)m;
- (TGLinkPreviewPresentation *)richPreviewFor:(TGMessagePresentation *)m;
- (UIImage *)previewImageFor:(TGLinkPreviewPresentation *)preview;
- (void)fetchMissingReactionChips;
- (void)fetchMissingLinkPreviews;
- (void)fetchMissingRichMessageCovers;

@end
