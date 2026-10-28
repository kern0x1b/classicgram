#import <UIKit/UIKit.h>

@class TDError;

@interface TGBotAddToChat : NSObject

+ (void)presentForLink:(NSString *)link
		fromController:(UIViewController *)owner
			completion:(void (^)(int64_t chatId, TDError *error))completion;

@end
