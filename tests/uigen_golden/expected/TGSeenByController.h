#import "TGTableScreenController.h"
#import "TGSeenByBridge.h"

@interface TGSeenByController : TGTableScreenController

@property (nonatomic, weak) id<TGSeenByBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSeenByBridge>)bridge;

@end
