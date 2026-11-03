#import "TGTableScreenController.h"
#import "TGSimilarChannelsBridge.h"

@interface TGSimilarChannelsController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGSimilarChannelsItem> item);

@property (nonatomic, weak) id<TGSimilarChannelsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSimilarChannelsBridge>)bridge;

@end
