#import "TGTableScreenController.h"
#import "TGChatEventsBridge.h"

@interface TGChatEventsController : TGTableScreenController

@property (nonatomic, weak) id<TGChatEventsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatEventsBridge>)bridge;

@end
