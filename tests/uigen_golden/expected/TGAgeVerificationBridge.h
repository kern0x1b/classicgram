#import <Foundation/Foundation.h>
#import "TGAgeVerificationContent.h"

@protocol TGAgeVerificationBridge <NSObject>

- (TGAgeVerificationContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)verifyPressed;

@end
