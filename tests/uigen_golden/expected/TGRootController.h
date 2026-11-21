#import "TGTableScreenController.h"
#import "TGRootBridge.h"

@interface TGRootController : TGTableScreenController

@property (nonatomic, weak) id<TGRootBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGRootBridge>)bridge;

@end
