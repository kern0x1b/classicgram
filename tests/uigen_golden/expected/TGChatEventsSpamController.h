#import "TGTableScreenController.h"
#import "TGChatEventsSpamBridge.h"

@interface TGChatEventsSpamController : TGTableScreenController

@property (nonatomic, weak) id<TGChatEventsSpamBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatEventsSpamBridge>)bridge;

@end
