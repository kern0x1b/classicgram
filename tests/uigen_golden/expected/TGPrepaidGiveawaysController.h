#import "TGTableScreenController.h"
#import "TGPrepaidGiveawaysBridge.h"

@interface TGPrepaidGiveawaysController : TGTableScreenController

@property (nonatomic, weak) id<TGPrepaidGiveawaysBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPrepaidGiveawaysBridge>)bridge;

@end
