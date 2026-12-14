#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Summary)
- (void)summarizeMessage:(int64_t)messageId;
- (BOOL)aiPremiumRequiredFor:(NSString *)errorMessage;

@end
