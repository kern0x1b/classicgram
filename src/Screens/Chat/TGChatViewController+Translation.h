#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Translation)
- (void)translateMessage:(int64_t)messageId;
- (void)autoTranslateMessagesIfNeeded:(NSArray *)messages;
- (void)revertAutoTranslatedMessages;

@end
