#import "TGTableScreenController.h"
#import "TGGroupAddMembersBridge.h"

@interface TGGroupAddMembersController : TGTableScreenController

@property (nonatomic, weak) id<TGGroupAddMembersBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGGroupAddMembersBridge>)bridge;

@end
