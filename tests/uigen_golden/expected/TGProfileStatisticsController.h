#import "TGTableScreenController.h"
#import "TGProfileStatisticsBridge.h"

@interface TGProfileStatisticsController : TGTableScreenController

@property (nonatomic, weak) id<TGProfileStatisticsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGProfileStatisticsBridge>)bridge;

@end
