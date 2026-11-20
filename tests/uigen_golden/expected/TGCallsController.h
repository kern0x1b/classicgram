#import "TGTableScreenController.h"
#import "TGCallsBridge.h"

@interface TGCallsController : TGTableScreenController

@property (nonatomic, weak) id<TGCallsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGCallsBridge>)bridge;

@end
