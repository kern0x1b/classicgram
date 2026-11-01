#import "TGTableScreenController.h"
#import "TGSimilarChannelsBridge.h"

@interface TGSimilarChannelsController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGSimilarChannelsItem> item);

- (instancetype)initWithBridge:(id<TGSimilarChannelsBridge>)bridge;

@end
