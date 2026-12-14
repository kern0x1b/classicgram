#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (NavigationBar)
- (BOOL)isPushedList;
- (NSString *)backTitle;
- (void)backTapped;
- (void)editTapped;
- (void)editHeld:(UILongPressGestureRecognizer *)hold;
- (UIView *)titleStatusView;

@end
