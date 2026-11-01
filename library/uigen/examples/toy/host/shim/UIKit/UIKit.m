#import "UIKit.h"

@implementation UIView

- (BOOL)endEditing:(BOOL)force {
    return NO;
}

@end

@implementation UIScrollView
@end

@implementation UITableView
@end

@implementation UIViewController

- (void)viewDidLoad {
}

@end

@implementation UINavigationController

- (void)pushViewController:(UIViewController *)controller animated:(BOOL)animated {
}

- (UIViewController *)popViewControllerAnimated:(BOOL)animated {
    return nil;
}

@end

@implementation UITableViewController
@end
