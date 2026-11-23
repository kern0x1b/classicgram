#import <Foundation/Foundation.h>
#import "TGSecretChatContent.h"

@protocol TGSecretChatBridge <NSObject>

- (TGSecretChatContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)chooseDefaultTTL;
- (void)chooseTTL;
- (void)confirmTerminate;
- (void)openChat;

@end
