#import "TGTableScreenController.h"
#import "TGPollVoteStatisticsBridge.h"

@interface TGPollVoteStatisticsController : TGTableScreenController

@property (nonatomic, weak) id<TGPollVoteStatisticsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPollVoteStatisticsBridge>)bridge;

@end
