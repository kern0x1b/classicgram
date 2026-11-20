#import "TGTableScreenController.h"
#import "TGAppearanceBridge.h"

@interface TGAppearanceController : TGTableScreenController

@property (nonatomic, weak) id<TGAppearanceBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAppearanceBridge>)bridge;

@end
