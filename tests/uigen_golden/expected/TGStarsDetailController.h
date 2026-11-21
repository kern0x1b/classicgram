#import "TGTableScreenController.h"
#import "TGStarsDetailBridge.h"

@interface TGStarsDetailController : TGTableScreenController

@property (nonatomic, weak) id<TGStarsDetailBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStarsDetailBridge>)bridge;

@end
