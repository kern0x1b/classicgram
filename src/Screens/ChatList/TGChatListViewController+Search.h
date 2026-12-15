#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (Search)
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar;
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar;
- (void)prefetchOpenHistoryForChat:(int64_t)chatId;

@end
