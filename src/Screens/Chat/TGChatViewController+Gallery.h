#import "TGChatViewControllerInternal.h"
#import "TGMediaViewItem.h"

@interface TGChatViewController (Gallery)
- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error
				 contextInfo:(void *)contextInfo;
- (TGMediaViewItem *)galleryItemForMessage:(TGMessagePresentation *)m;
- (NSArray<TGMediaViewItem *> *)galleryItemsForMessageId:(int64_t)messageId index:(NSInteger *)index;
- (void)showGalleryForMessage:(TGMessagePresentation *)m;
- (void)showGalleryForLinkPreview:(TGLinkPreviewPresentation *)preview;

@end
