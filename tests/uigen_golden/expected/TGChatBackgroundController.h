#import "TGTableScreenController.h"
#import "TGChatBackgroundBridge.h"

@interface TGChatBackgroundController : TGTableScreenController

@property (nonatomic, weak) id<TGChatBackgroundBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatBackgroundBridge>)bridge;

@end
