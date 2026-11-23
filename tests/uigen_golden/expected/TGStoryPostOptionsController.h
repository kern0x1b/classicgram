#import "TGTableScreenController.h"
#import "TGStoryPostOptionsBridge.h"

@interface TGStoryPostOptionsController : TGTableScreenController

@property (nonatomic, weak) id<TGStoryPostOptionsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStoryPostOptionsBridge>)bridge;

@end
