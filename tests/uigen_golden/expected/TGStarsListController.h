#import "TGTableScreenController.h"
#import "TGStarsListBridge.h"

@interface TGStarsListController : TGTableScreenController

@property (nonatomic, weak) id<TGStarsListBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStarsListBridge>)bridge;

@end
