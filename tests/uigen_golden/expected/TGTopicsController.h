#import "TGTableScreenController.h"
#import "TGTopicsBridge.h"

@interface TGTopicsController : TGTableScreenController

@property (nonatomic, weak) id<TGTopicsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGTopicsBridge>)bridge;

@end
