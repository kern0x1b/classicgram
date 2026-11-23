#import "TGTableScreenController.h"
#import "TGScheduledMessagesBridge.h"

@interface TGScheduledMessagesController : TGTableScreenController

@property (nonatomic, weak) id<TGScheduledMessagesBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGScheduledMessagesBridge>)bridge;

@end
