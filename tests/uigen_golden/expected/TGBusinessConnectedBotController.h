#import "TGTableScreenController.h"
#import "TGBusinessConnectedBotBridge.h"

@interface TGBusinessConnectedBotController : TGTableScreenController

@property (nonatomic, weak) id<TGBusinessConnectedBotBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBusinessConnectedBotBridge>)bridge;

@end
