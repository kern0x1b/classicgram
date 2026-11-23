#import "TGTableScreenController.h"
#import "TGCloseFriendsBridge.h"

@interface TGCloseFriendsController : TGTableScreenController

@property (nonatomic, weak) id<TGCloseFriendsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGCloseFriendsBridge>)bridge;

@end
