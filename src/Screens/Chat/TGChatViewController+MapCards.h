#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MapCards)
- (BOOL)messageCarriesMapCard:(TGMessagePresentation *)m;
- (UIImage *)mapCardFor:(TGMessagePresentation *)m;
- (void)invalidateMapCacheForMessage:(TGMessagePresentation *)message;
- (void)invalidateLinkPreviewForMessage:(TGMessagePresentation *)message;

@end
