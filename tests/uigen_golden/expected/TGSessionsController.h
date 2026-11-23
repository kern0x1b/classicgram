#import "TGTableScreenController.h"
#import "TGSessionsBridge.h"

@interface TGSessionsController : TGTableScreenController

@property (nonatomic, weak) id<TGSessionsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSessionsBridge>)bridge;

@end
