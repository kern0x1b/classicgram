#import "TGTableScreenController.h"
#import "TGSupergroupUsernamesBridge.h"

@interface TGSupergroupUsernamesController : TGTableScreenController

@property (nonatomic, weak) id<TGSupergroupUsernamesBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSupergroupUsernamesBridge>)bridge;

@end
