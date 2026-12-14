#import <UIKit/UIKit.h>

@interface TGProgressHUD : UIView

+ (TGProgressHUD *)showInView:(UIView *)view blocking:(BOOL)blocking;

@property (nonatomic, copy) NSString *text;

- (void)dismiss;

@end
