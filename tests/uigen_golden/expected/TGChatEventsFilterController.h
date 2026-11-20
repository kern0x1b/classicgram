#import "TGTableScreenController.h"
#import "TGChatEventsFilterBridge.h"

@interface TGChatEventsFilterController : TGTableScreenController

@property (nonatomic, weak) id<TGChatEventsFilterBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatEventsFilterBridge>)bridge;

@end
