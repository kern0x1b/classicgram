#import "TGTableScreenController.h"
#import "TGCallDetailBridge.h"

@interface TGCallDetailController : TGTableScreenController

@property (nonatomic, weak) id<TGCallDetailBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGCallDetailBridge>)bridge;

@end
