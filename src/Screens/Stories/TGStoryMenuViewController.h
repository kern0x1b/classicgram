#import <UIKit/UIKit.h>
#import "TGStoryMenuScreenController.h"

@interface TGStoryMenuViewController : TGStoryMenuScreenController

@property (nonatomic, assign) int64_t chatId;

+ (void)pushMenuForChatId:(int64_t)chatId
					title:(NSString *)title
					 from:(UIViewController *)host;

@end
