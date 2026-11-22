#import "TGTableScreenController.h"
#import "TGStorageBridge.h"

@interface TGStorageController : TGTableScreenController

@property (nonatomic, weak) id<TGStorageBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStorageBridge>)bridge;

@end
