#import "TGTableScreenController.h"
#import "TGChatListLayoutBridge.h"

@interface TGChatListLayoutController : TGTableScreenController

@property (nonatomic, weak) id<TGChatListLayoutBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatListLayoutBridge>)bridge;

@end
