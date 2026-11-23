#import <Foundation/Foundation.h>
#import "TGBotVerificationContent.h"

@protocol TGBotVerificationBridge <NSObject>

- (TGBotVerificationContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)askForBotUsername;
- (void)askForGrantTarget;
- (void)askForRevokeTarget;

@end
