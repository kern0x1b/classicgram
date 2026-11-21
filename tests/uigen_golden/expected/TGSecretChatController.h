#import "TGTableScreenController.h"
#import "TGSecretChatBridge.h"

@interface TGSecretChatController : TGTableScreenController

@property (nonatomic, weak) id<TGSecretChatBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSecretChatBridge>)bridge;

@end
