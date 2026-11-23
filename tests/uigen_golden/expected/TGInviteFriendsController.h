#import "TGTableScreenController.h"
#import "TGInviteFriendsBridge.h"

@interface TGInviteFriendsController : TGTableScreenController

@property (nonatomic, weak) id<TGInviteFriendsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGInviteFriendsBridge>)bridge;

@end
