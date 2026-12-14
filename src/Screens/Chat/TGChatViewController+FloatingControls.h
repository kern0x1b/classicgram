#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (FloatingControls)
- (void)setFloatingButton:(UIButton *)button shown:(BOOL)shown;
- (void)updateScrollDownButton;
- (void)updateScrollDownBadge:(NSInteger)unread;
- (void)layoutFloatingButtons;
- (void)centreEmptyPlate;
- (void)updateEmptyState;

@end
