#import "TGTableScreenController.h"
#import "TGSecurityStepBridge.h"

@interface TGSecurityStepController : TGTableScreenController

@property (nonatomic, weak) id<TGSecurityStepBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSecurityStepBridge>)bridge;

@end
