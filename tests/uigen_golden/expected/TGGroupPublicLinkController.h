#import "TGTableScreenController.h"
#import "TGGroupPublicLinkBridge.h"

@interface TGGroupPublicLinkController : TGTableScreenController

@property (nonatomic, weak) id<TGGroupPublicLinkBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGGroupPublicLinkBridge>)bridge;

@end
