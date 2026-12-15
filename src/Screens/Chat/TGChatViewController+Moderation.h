#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Moderation)
- (void)offerModerationForMessage:(TGMessagePresentation *)m;
- (void)runModerationAction:(NSString *)action;
- (void)performModerationAction:(NSString *)action;

@end
