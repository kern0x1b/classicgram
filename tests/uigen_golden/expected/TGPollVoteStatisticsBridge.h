#import <Foundation/Foundation.h>
#import "TGPollVoteStatisticsContent.h"

@protocol TGPollVoteStatisticsBridge <NSObject>

- (TGPollVoteStatisticsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;

@end
