#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (SendState)
- (NSString *)sendStateForMessage:(TGMessagePresentation *)m;
- (BOOL)canResendMessage:(TGMessagePresentation *)m;

@end
