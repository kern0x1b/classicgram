#import "TGTableScreenController.h"
#import "TGPremiumOverviewBridge.h"

@interface TGPremiumOverviewController : TGTableScreenController

@property (nonatomic, weak) id<TGPremiumOverviewBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPremiumOverviewBridge>)bridge;

@end
