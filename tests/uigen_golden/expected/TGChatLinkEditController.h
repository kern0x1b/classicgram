#import "TGTableScreenController.h"
#import "TGChatLinkEditBridge.h"

@interface TGChatLinkEditController : TGTableScreenController

@property (nonatomic, weak) id<TGChatLinkEditBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatLinkEditBridge>)bridge;

@end
