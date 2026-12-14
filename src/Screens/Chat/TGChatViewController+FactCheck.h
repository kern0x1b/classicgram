#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (FactCheck)
- (void)showFactCheckPromptForMessage:(int64_t)messageId existing:(NSString *)existing;
- (void)presentFactCheckFieldWithText:(NSString *)existing;
- (void)applyFactCheckText:(NSString *)text;

@end
