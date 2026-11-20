#import "TGTableScreenController.h"
#import "TGHiddenStoriesBridge.h"

@interface TGHiddenStoriesController : TGTableScreenController

@property (nonatomic, weak) id<TGHiddenStoriesBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGHiddenStoriesBridge>)bridge;

@end
