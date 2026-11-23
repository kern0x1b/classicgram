#import "TGTableScreenController.h"
#import "TGBusinessStartPageBridge.h"

@interface TGBusinessStartPageController : TGTableScreenController

@property (nonatomic, weak) id<TGBusinessStartPageBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBusinessStartPageBridge>)bridge;

@end
