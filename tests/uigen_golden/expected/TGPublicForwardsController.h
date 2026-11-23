#import "TGTableScreenController.h"
#import "TGPublicForwardsBridge.h"

@interface TGPublicForwardsController : TGTableScreenController

@property (nonatomic, weak) id<TGPublicForwardsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPublicForwardsBridge>)bridge;

@end
