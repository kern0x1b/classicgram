#import "TGTableScreenController.h"
#import "TGAutosaveBridge.h"

@interface TGAutosaveController : TGTableScreenController

@property (nonatomic, weak) id<TGAutosaveBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAutosaveBridge>)bridge;

@end
