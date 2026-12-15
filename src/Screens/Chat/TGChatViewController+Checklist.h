#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Checklist)
- (void)performDeleteChecklistTask;
- (void)handleChecklistAddAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex;
- (void)handleChecklistEditAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex;
- (void)promptAddChecklistTaskForRow:(NSInteger)row;
- (void)toggleChecklistTaskAtIndex:(NSUInteger)index atRow:(NSInteger)row;
- (void)showChecklistTaskMenuAtIndex:(NSUInteger)index atRow:(NSInteger)row;
- (void)runChecklistTaskMenuOption:(NSString *)chosen;
- (void)promptEditChecklistTaskWithText:(NSString *)text;
- (void)promptDeleteChecklistTask;

@end
