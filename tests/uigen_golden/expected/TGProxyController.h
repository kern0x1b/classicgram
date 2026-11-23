#import "TGTableScreenController.h"
#import "TGProxyBridge.h"

@interface TGProxyController : TGTableScreenController

@property (nonatomic, weak) id<TGProxyBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGProxyBridge>)bridge;

@end
