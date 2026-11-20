#import "TGTableScreenController.h"
#import "TGOwnedSetsBridge.h"

@interface TGOwnedSetsController : TGTableScreenController

@property (nonatomic, weak) id<TGOwnedSetsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGOwnedSetsBridge>)bridge;

@end
