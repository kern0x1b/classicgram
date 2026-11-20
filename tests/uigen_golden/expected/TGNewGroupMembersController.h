#import "TGTableScreenController.h"
#import "TGNewGroupMembersBridge.h"

@interface TGNewGroupMembersController : TGTableScreenController

@property (nonatomic, weak) id<TGNewGroupMembersBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGNewGroupMembersBridge>)bridge;

@end
