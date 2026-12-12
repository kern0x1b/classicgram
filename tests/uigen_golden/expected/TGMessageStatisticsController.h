#import "TGTableScreenController.h"
#import "TGMessageStatisticsBridge.h"

@interface TGMessageStatisticsController : TGTableScreenController

@property (nonatomic, weak) id<TGMessageStatisticsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGMessageStatisticsBridge>)bridge;

@end
