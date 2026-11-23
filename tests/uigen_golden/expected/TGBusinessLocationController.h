#import "TGTableScreenController.h"
#import "TGBusinessLocationBridge.h"

@interface TGBusinessLocationController : TGTableScreenController

@property (nonatomic, weak) id<TGBusinessLocationBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBusinessLocationBridge>)bridge;

@end
