#import "TGTableScreenController.h"
#import "TGPublicPostSearchBridge.h"

@interface TGPublicPostSearchController : TGTableScreenController

@property (nonatomic, weak) id<TGPublicPostSearchBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPublicPostSearchBridge>)bridge;

@end
