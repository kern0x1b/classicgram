#import "TGTableScreenController.h"
#import "TGStoryMenuBridge.h"

@interface TGStoryMenuController : TGTableScreenController

@property (nonatomic, weak) id<TGStoryMenuBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStoryMenuBridge>)bridge;

@end
