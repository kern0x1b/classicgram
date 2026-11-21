#import "TGTableScreenController.h"
#import "TGEditProfileBridge.h"

@interface TGEditProfileController : TGTableScreenController

@property (nonatomic, weak) id<TGEditProfileBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGEditProfileBridge>)bridge;

@end
