#import <Foundation/Foundation.h>
#import "TGSecurityStepContent.h"

@protocol TGSecurityStepBridge <NSObject>

- (TGSecurityStepContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)cancelPressed;
- (void)setEnteredText:(NSString *)value;
- (void)skip;
- (void)submit;

@end
