#import <UIKit/UIKit.h>
#import "TGStoryMenuController.h"

@interface TGStoryMenuViewController : TGStoryMenuController

@property (nonatomic, assign) int64_t chatId;

+ (void)pushMenuForChatId:(int64_t)chatId
					title:(NSString *)title
					 from:(UIViewController *)host;

@end
