#import "TGTableScreenController.h"
#import "TGChatEventsOtherBridge.h"

@interface TGChatEventsOtherController : TGTableScreenController

@property (nonatomic, weak) id<TGChatEventsOtherBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatEventsOtherBridge>)bridge;

@end
