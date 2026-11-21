#import "TGTableScreenController.h"
#import "TGMemberRightsBridge.h"

@interface TGMemberRightsController : TGTableScreenController

@property (nonatomic, weak) id<TGMemberRightsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGMemberRightsBridge>)bridge;

@end
