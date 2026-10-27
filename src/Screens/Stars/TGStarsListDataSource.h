#import <UIKit/UIKit.h>
#import "TGStarsListScreen.h"

@class TGStarsListViewController;

@interface TGStarsListDataSource : NSObject <TGStarsListScreenSource>

@property (nonatomic, weak) TGStarsListViewController *controller;

@end
