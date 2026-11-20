#import "TGTableScreenController.h"
#import "TGPremiumListBridge.h"

@interface TGPremiumListController : TGTableScreenController

@property (nonatomic, weak) id<TGPremiumListBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPremiumListBridge>)bridge;

@end
