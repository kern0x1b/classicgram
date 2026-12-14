#import <UIKit/UIKit.h>

@interface TGInAppBannerView : UIView

+ (void)showInView:(UIView *)view title:(NSString *)title body:(NSString *)body onTap:(void (^)(void))onTap;
+ (void)dismiss;

@end
