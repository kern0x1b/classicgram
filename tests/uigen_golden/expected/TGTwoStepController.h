#import "TGTableScreenController.h"
#import "TGTwoStepBridge.h"

@interface TGTwoStepController : TGTableScreenController

@property (nonatomic, weak) id<TGTwoStepBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGTwoStepBridge>)bridge;

@end
