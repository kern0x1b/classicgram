#import "TGTableScreenController.h"
#import "TGTopicComposeBridge.h"

@interface TGTopicComposeController : TGTableScreenController

@property (nonatomic, weak) id<TGTopicComposeBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGTopicComposeBridge>)bridge;

@end
