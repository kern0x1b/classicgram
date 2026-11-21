#import "TGTableScreenController.h"
#import "TGSearchBridge.h"

@interface TGSearchController : TGTableScreenController

@property (nonatomic, weak) id<TGSearchBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSearchBridge>)bridge;

@end
