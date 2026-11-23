#import "TGTableScreenController.h"
#import "TGChatLinksBridge.h"

@interface TGChatLinksController : TGTableScreenController

@property (nonatomic, weak) id<TGChatLinksBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatLinksBridge>)bridge;

@end
