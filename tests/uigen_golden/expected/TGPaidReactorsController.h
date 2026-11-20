#import "TGTableScreenController.h"
#import "TGPaidReactorsBridge.h"

@interface TGPaidReactorsController : TGTableScreenController

@property (nonatomic, weak) id<TGPaidReactorsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPaidReactorsBridge>)bridge;

@end
