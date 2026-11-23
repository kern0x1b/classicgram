#import "TGTableScreenController.h"
#import "TGOldChannelsBridge.h"

@interface TGOldChannelsController : TGTableScreenController

@property (nonatomic, weak) id<TGOldChannelsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGOldChannelsBridge>)bridge;

@end
