#import <UIKit/UIKit.h>
#import "TGBotSearchController.h"

@interface TGBusinessBotSearchViewController : TGBotSearchController

@property (nonatomic, copy) void (^onPick)(int64_t userId, NSString *name);

@end
