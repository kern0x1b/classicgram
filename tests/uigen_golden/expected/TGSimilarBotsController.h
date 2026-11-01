#import "TGTableScreenController.h"
#import "TGSimilarBotsBridge.h"

@interface TGSimilarBotsController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGSimilarBotsItem> item);

- (instancetype)initWithBridge:(id<TGSimilarBotsBridge>)bridge;

@end
