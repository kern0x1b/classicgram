#import "TGTableScreenController.h"
#import "TGSimilarBotsBridge.h"

@interface TGSimilarBotsController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGSimilarBotsItem> item);

@property (nonatomic, weak) id<TGSimilarBotsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSimilarBotsBridge>)bridge;

@end
