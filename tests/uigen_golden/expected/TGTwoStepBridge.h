#import <Foundation/Foundation.h>
#import "TGTwoStepContent.h"

@protocol TGTwoStepBridge <NSObject>

- (TGTwoStepContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)isLoading;
- (BOOL)isUnset;
- (BOOL)hasPassword;
- (BOOL)hasHint;
- (NSString *)hint;
- (NSString *)passwordStatusText;
- (BOOL)showsEmailCode;
- (BOOL)showsChangeEmail;
- (BOOL)showsSetupEmail;
- (BOOL)awaitingCancellableReset;
- (BOOL)canStartReset;
- (NSString *)statusFooter;
- (NSString *)removalFooter;
- (void)confirmDisablingPassword;
- (void)recoveryEmailPressed;
- (void)resetRowPressed;
- (void)startChangePassword;
- (void)startSetPassword;

@end
