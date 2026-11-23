#import "TGTableScreenController.h"
#import "TGConnectedWebsitesBridge.h"

@interface TGConnectedWebsitesController : TGTableScreenController

@property (nonatomic, weak) id<TGConnectedWebsitesBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGConnectedWebsitesBridge>)bridge;

@end
