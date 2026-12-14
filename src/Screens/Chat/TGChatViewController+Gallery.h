#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Gallery)
- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error
				 contextInfo:(void *)contextInfo;
- (NSDictionary *)galleryItemForMessage:(TGMessagePresentation *)m;
- (NSArray *)galleryItemsForMessageId:(int64_t)messageId index:(NSInteger *)index;
- (void)showGalleryForMessage:(TGMessagePresentation *)m;
- (void)showGalleryForLinkPreview:(TGLinkPreviewPresentation *)preview;

@end
