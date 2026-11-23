#import "TGTableScreenController.h"
#import "TGInviteLinksBridge.h"

@interface TGInviteLinksController : TGTableScreenController

@property (nonatomic, weak) id<TGInviteLinksBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGInviteLinksBridge>)bridge;

@end
