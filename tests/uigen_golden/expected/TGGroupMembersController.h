#import "TGTableScreenController.h"
#import "TGGroupMembersBridge.h"

@interface TGGroupMembersController : TGTableScreenController

@property (nonatomic, weak) id<TGGroupMembersBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGGroupMembersBridge>)bridge;

@end
