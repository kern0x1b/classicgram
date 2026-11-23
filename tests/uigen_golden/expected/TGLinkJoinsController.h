#import "TGTableScreenController.h"
#import "TGLinkJoinsBridge.h"

@interface TGLinkJoinsController : TGTableScreenController

@property (nonatomic, weak) id<TGLinkJoinsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGLinkJoinsBridge>)bridge;

@end
