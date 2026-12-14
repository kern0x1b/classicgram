#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Document)
- (void)finishSendingDocumentAtPath:(NSString *)path;
- (void)sendOriginalAssetAsDocumentAtURL:(NSURL *)assetURL fallbackImage:(UIImage *)fallbackImage;

@end
