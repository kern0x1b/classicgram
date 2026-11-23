#import "TGTableScreenController.h"
#import "TGDirectMessagesBridge.h"

@interface TGDirectMessagesController : TGTableScreenController

@property (nonatomic, weak) id<TGDirectMessagesBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGDirectMessagesBridge>)bridge;

@end
