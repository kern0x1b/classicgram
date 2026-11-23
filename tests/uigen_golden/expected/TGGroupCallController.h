#import "TGTableScreenController.h"
#import "TGGroupCallBridge.h"

@interface TGGroupCallController : TGTableScreenController

@property (nonatomic, weak) id<TGGroupCallBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGGroupCallBridge>)bridge;

@end
