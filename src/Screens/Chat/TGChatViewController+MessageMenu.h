#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MessageMenu)
- (void)anchorSheetToView:(UIView *)view;
- (void)anchorSheetToRect:(CGRect)rect inView:(UIView *)view;
- (void)anchorSheetToRow:(NSInteger)row;
- (void)performMessageAction:(NSString *)action;

@end
