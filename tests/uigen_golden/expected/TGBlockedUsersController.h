#import "TGTableScreenController.h"
#import "TGBlockedUsersBridge.h"

@interface TGBlockedUsersController : TGTableScreenController

@property (nonatomic, weak) id<TGBlockedUsersBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBlockedUsersBridge>)bridge;

@end
