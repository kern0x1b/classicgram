#import "TGTableScreenController.h"
#import "TGAccountUsernamesBridge.h"

@interface TGAccountUsernamesController : TGTableScreenController

@property (nonatomic, weak) id<TGAccountUsernamesBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAccountUsernamesBridge>)bridge;

@end
