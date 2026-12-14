#import <UIKit/UIKit.h>

@class TDError;

@interface TGBotAddToChat : NSObject

+ (void)presentForLink:(NSString *)link
		fromController:(UIViewController *)owner
			anchorRect:(CGRect)anchorRect
			anchorView:(UIView *)anchorView
			completion:(void (^)(int64_t chatId, TDError *error))completion;

@end
