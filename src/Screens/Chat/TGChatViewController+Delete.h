#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Delete)
- (void)deleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone;
- (void)performDeleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone;
- (void)restoreDeletedMessages:(NSArray *)removed;

@end
