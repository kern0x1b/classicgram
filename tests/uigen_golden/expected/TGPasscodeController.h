#import "TGTableScreenController.h"
#import "TGPasscodeBridge.h"

@interface TGPasscodeController : TGTableScreenController

@property (nonatomic, weak) id<TGPasscodeBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPasscodeBridge>)bridge;

@end
