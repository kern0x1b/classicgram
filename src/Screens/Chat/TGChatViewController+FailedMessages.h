#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (FailedMessages)
- (void)offerResendOfMessage:(int64_t)messageId;
- (void)runFailedMessageOption:(NSString *)chosen;
- (void)dropMessageWithId:(int64_t)messageId;

@end
