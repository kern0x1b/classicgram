#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (Archive)
- (BOOL)archiveBannerAllowed;
- (void)toggleArchiveHiddenByDefaultFromCell:(TGChatCell *)cell;
- (void)archiveRowTapped;

@end
