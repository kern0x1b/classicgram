#import "TGTableScreenController.h"
#import "TGCollectibleInfoBridge.h"

@interface TGCollectibleInfoController : TGTableScreenController

@property (nonatomic, weak) id<TGCollectibleInfoBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGCollectibleInfoBridge>)bridge;

@end
