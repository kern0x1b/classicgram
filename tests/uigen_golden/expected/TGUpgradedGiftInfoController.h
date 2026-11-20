#import "TGTableScreenController.h"
#import "TGUpgradedGiftInfoBridge.h"

@interface TGUpgradedGiftInfoController : TGTableScreenController

@property (nonatomic, weak) id<TGUpgradedGiftInfoBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGUpgradedGiftInfoBridge>)bridge;

@end
