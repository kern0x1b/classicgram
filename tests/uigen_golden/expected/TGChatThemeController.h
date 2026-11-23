#import "TGTableScreenController.h"
#import "TGChatThemeBridge.h"

@interface TGChatThemeController : TGTableScreenController

@property (nonatomic, weak) id<TGChatThemeBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatThemeBridge>)bridge;

@end
