#import <UIKit/UIKit.h>

@interface UIViewController (TGListPopover)

- (void)tg_presentListController:(UIViewController *)content fromRect:(CGRect)rect inView:(UIView *)view;
- (void)tg_presentListController:(UIViewController *)content fromBarButtonItem:(UIBarButtonItem *)item;
- (void)tg_dismissListControllerAnimated:(BOOL)animated completion:(void (^)(void))completion;

@end
