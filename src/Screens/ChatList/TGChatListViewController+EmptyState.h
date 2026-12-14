#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (EmptyState)
- (void)buildOverscrollFiller;
- (NSDictionary *)emptyStateWording;
- (void)emptyActionButtonTapped;
- (void)layoutEmptyContent;

@end
