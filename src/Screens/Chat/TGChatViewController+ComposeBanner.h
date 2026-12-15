#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (ComposeBanner)
- (void)clearComposeState;
- (void)cancelComposeState;
- (void)setComposeMode:(TGComposeMode)mode messageId:(int64_t)messageId;
- (void)showComposeBanner:(NSString *)text;

@end
