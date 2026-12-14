#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (History)
- (void)reload;
- (void)reloadForChatIdentityChangedTo:(int64_t)newChatId;
- (void)refreshCommentThreadStateIfStale;

@end
