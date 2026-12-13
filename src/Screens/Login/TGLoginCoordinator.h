#import <UIKit/UIKit.h>
#import "TGCoordinator.h"
#import "TGLoginViewController.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGLoginCoordinator : TGCoordinator

@property (nonatomic, strong, readonly, nullable) TGLoginViewController *loginViewController;
@property (nonatomic, assign) BOOL cancellable;

@property (nonatomic, copy, nullable) void (^onCancelled)(void);
@property (nonatomic, copy, nullable) void (^onPhoneSubmitted)(NSString *phoneNumber);
@property (nonatomic, copy, nullable) void (^onCodeSubmitted)(NSString *code);
@property (nonatomic, copy, nullable) void (^onPasswordSubmitted)(NSString *password);

- (instancetype)initWithWindow:(UIWindow *)window;
- (void)start;
- (void)finish;

// The phone step is a screen of its own, pushed over the login controller. It
// is shown while TDLib waits for a phone number, and taken off once the flow
// moves on to a later step.
- (void)showPhoneStep;
- (void)leavePhoneStep;

// The code step is pushed over the phone step while TDLib waits for a code. Its
// Back logs out and returns to the phone step.
- (void)showCodeStep;
- (void)leaveCodeStep;

// The password step is pushed while TDLib waits for a password. Forgot leads to
// the recovery steps, which stay on the stack until the password state is left.
- (void)showPasswordStepWithHint:(nullable NSString *)hint recoveryEmailPattern:(nullable NSString *)recoveryEmailPattern;
- (void)leavePasswordStep;

// The email address step, and the email code step once a code has been sent.
// Both are taken off once TDLib moves past them.
- (void)showEmailStep;
- (void)showEmailCodeStep:(nullable NSString *)pattern;
- (void)leaveEmailFamily;
- (void)showRegistrationStep;
- (void)leaveRegistrationStep;

@end

NS_ASSUME_NONNULL_END
