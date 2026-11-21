#import "TGTableScreenController.h"
#import "TGProfileBridge.h"

@interface TGProfileController : TGTableScreenController

@property (nonatomic, weak) id<TGProfileBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGProfileBridge>)bridge;

@end
