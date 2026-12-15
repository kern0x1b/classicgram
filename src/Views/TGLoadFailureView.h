#import <UIKit/UIKit.h>

@interface TGLoadFailureView : NSObject

+ (void)showInView:(UIView *)host text:(NSString *)text;
+ (void)hideInView:(UIView *)host;

@end
