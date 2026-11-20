#import "TGTableScreenController.h"
#import "TGStarsOverviewBridge.h"

@interface TGStarsOverviewController : TGTableScreenController

@property (nonatomic, weak) id<TGStarsOverviewBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStarsOverviewBridge>)bridge;

@end
