#import "TGTableScreenController.h"
#import "TGProxyEditBridge.h"

@interface TGProxyEditController : TGTableScreenController

@property (nonatomic, weak) id<TGProxyEditBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGProxyEditBridge>)bridge;

@end
