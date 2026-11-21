#import "TGTableScreenController.h"
#import "TGFrozenAccountBridge.h"

@interface TGFrozenAccountController : TGTableScreenController

@property (nonatomic, weak) id<TGFrozenAccountBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGFrozenAccountBridge>)bridge;

@end
