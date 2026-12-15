#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (History)
- (void)applyHistory:(NSArray *)messages final:(BOOL)final partial:(BOOL)partial;
- (void)reload;
- (void)reloadForChatIdentityChangedTo:(int64_t)newChatId;
- (void)refreshCommentThreadStateIfStale;

@end
