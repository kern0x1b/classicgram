#import "TGTableScreenController.h"
#import "TGGiftPremiumBridge.h"

@interface TGGiftPremiumController : TGTableScreenController

@property (nonatomic, weak) id<TGGiftPremiumBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGGiftPremiumBridge>)bridge;

@end
