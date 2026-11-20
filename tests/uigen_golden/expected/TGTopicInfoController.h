#import "TGTableScreenController.h"
#import "TGTopicInfoBridge.h"

@interface TGTopicInfoController : TGTableScreenController

@property (nonatomic, weak) id<TGTopicInfoBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGTopicInfoBridge>)bridge;

@end
