#import "TGTableScreenController.h"
#import "TGSessionDetailBridge.h"

@interface TGSessionDetailController : TGTableScreenController

@property (nonatomic, weak) id<TGSessionDetailBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSessionDetailBridge>)bridge;

@end
