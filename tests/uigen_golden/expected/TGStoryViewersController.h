#import "TGTableScreenController.h"
#import "TGStoryViewersBridge.h"

@interface TGStoryViewersController : TGTableScreenController

@property (nonatomic, weak) id<TGStoryViewersBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStoryViewersBridge>)bridge;

@end
