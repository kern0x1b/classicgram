#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Pin)
- (void)showPinOptionsForMessage:(int64_t)messageId;
- (void)runPinOption:(NSString *)chosen;

@end
