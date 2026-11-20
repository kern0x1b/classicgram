#import "TGTableScreenController.h"
#import "TGProfileBoostsBridge.h"

@interface TGProfileBoostsController : TGTableScreenController

@property (nonatomic, weak) id<TGProfileBoostsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGProfileBoostsBridge>)bridge;

@end
