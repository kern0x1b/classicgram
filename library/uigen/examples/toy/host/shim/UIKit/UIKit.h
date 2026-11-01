#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

typedef NS_ENUM(NSInteger, NSTextAlignment) {
    NSTextAlignmentLeft,
    NSTextAlignmentCenter,
    NSTextAlignmentRight,
};

@class UINavigationController, UIColor, UIFont, UIImage, UIButton, UILabel, UISwitch, UIImageView, UITextField, UISearchBar, UITableViewCell, UINavigationBar, UIBarButtonItem, UIActivityIndicatorView, UIRefreshControl, UIScrollView, UIControl, UIGestureRecognizer, UILongPressGestureRecognizer, UINavigationItem;

@interface UIView : NSObject
- (BOOL)endEditing:(BOOL)force;
@end

@interface UIScrollView : UIView
@end

@interface UITableView : UIScrollView
@end

@interface UIViewController : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, weak) UINavigationController *navigationController;
- (void)viewDidLoad;
@end

@interface UINavigationController : UIViewController
@property (nonatomic, strong, readonly) UIView *view;
- (void)pushViewController:(UIViewController *)controller animated:(BOOL)animated;
- (UIViewController *)popViewControllerAnimated:(BOOL)animated;
@end

@interface UITableViewController : UIViewController
@property (nonatomic, strong) UITableView *tableView;
@end
