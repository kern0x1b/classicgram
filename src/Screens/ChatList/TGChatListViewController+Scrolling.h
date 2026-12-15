#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (Scrolling)
- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView;
- (BOOL)searchBarActive;
- (void)revealSearchBarIfPulled:(UIScrollView *)scrollView;
- (void)hideSearchBarIfScrolledPast:(UIScrollView *)scrollView;
- (void)scrollViewDidScroll:(UIScrollView *)scrollView;
- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate;
- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView;
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView;

@end
