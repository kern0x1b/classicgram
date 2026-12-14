#import <UIKit/UIKit.h>

@interface TGCallButton : NSObject

+ (UIButton *)buttonWithTitle:(NSString *)title asset:(NSString *)asset
						 frame:(CGRect)frame
							 target:(id)target
							 action:(SEL)action;

@end
