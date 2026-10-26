#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGBusinessBotSearchViewController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(int64_t userId, NSString *name);

@end
