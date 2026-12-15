#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (Banners)
- (UIButton *)bannerButtonWithTitle:(NSString *)title
							  frame:(CGRect)frame
							 action:(SEL)action
						destructive:(BOOL)destructive;

@end
