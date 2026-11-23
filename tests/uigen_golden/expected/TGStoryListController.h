#import "TGTableScreenController.h"
#import "TGStoryListBridge.h"

@interface TGStoryListController : TGTableScreenController

@property (nonatomic, weak) id<TGStoryListBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStoryListBridge>)bridge;

@end
