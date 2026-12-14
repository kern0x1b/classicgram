#import <UIKit/UIKit.h>

@interface TGStoryComposer : NSObject

+ (void)presentFrom:(UIViewController *)controller
			 anchor:(CGRect)anchor
		 completion:(void (^)(BOOL posted))completion;

+ (void)cancelAllForAccountSwitch;

@end
