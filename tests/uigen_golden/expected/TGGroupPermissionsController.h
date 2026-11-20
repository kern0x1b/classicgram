#import "TGTableScreenController.h"
#import "TGGroupPermissionsBridge.h"

@interface TGGroupPermissionsController : TGTableScreenController

@property (nonatomic, weak) id<TGGroupPermissionsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGGroupPermissionsBridge>)bridge;

@end
