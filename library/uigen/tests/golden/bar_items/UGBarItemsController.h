#import "UGTableScreenController.h"
#import "UGBarItemsBridge.h"

@interface UGBarItemsController : UGTableScreenController

@property (nonatomic, weak) id<UGBarItemsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<UGBarItemsBridge>)bridge;

@end
