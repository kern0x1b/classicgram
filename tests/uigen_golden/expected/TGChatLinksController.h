#import "TGTableScreenController.h"
#import "TGChatLinksBridge.h"

@interface TGChatLinksController : TGTableScreenController

- (instancetype)initWithBridge:(id<TGChatLinksBridge>)bridge;

@end
