#import "TGTableScreenController.h"
#import "TGStoryStatisticsBridge.h"

@interface TGStoryStatisticsController : TGTableScreenController

@property (nonatomic, weak) id<TGStoryStatisticsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStoryStatisticsBridge>)bridge;

@end
