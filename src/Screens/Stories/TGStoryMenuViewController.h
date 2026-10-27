#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGStoryMenuViewController : TGTableScreenController

@property (nonatomic, assign) int64_t chatId;

+ (void)pushMenuForChatId:(int64_t)chatId
					title:(NSString *)title
					 from:(UIViewController *)host;

@end
