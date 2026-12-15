#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (TableReload)
- (void)setNeedsTableReloadKeepingBottom;
- (void)setNeedsTableReloadFollowingBottom:(BOOL)follow;
- (void)setNeedsFetchMissingImages;
- (void)setNeedsTableReload;

@end
