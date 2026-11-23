#import "TGTableScreenController.h"
#import "TGPollOptionVotersBridge.h"

@interface TGPollOptionVotersController : TGTableScreenController

@property (nonatomic, weak) id<TGPollOptionVotersBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPollOptionVotersBridge>)bridge;

@end
