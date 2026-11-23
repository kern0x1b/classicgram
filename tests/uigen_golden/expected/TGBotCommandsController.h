#import "TGTableScreenController.h"
#import "TGBotCommandsBridge.h"

@interface TGBotCommandsController : TGTableScreenController

@property (nonatomic, weak) id<TGBotCommandsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBotCommandsBridge>)bridge;

@end
