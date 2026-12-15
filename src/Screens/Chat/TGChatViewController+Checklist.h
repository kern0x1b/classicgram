#import "TGChatViewControllerInternal.h"

@class TGAlertView;

@interface TGChatViewController (Checklist)
- (void)performDeleteChecklistTask;
- (void)handleChecklistAddAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
- (void)handleChecklistEditAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
- (void)promptAddChecklistTaskForRow:(NSInteger)row;
- (void)toggleChecklistTaskAtIndex:(NSUInteger)index atRow:(NSInteger)row;
- (void)showChecklistTaskMenuAtIndex:(NSUInteger)index atRow:(NSInteger)row;
- (void)runChecklistTaskMenuOption:(NSString *)chosen;
- (void)promptEditChecklistTaskWithText:(NSString *)text;
- (void)promptDeleteChecklistTask;

@end
