#import "TGTableScreenController.h"
#import "TGDataUsageBridge.h"

@interface TGDataUsageController : TGTableScreenController

@property (nonatomic, weak) id<TGDataUsageBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGDataUsageBridge>)bridge;

@end
