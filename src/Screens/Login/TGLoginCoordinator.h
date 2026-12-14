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

- (void)showPhoneStep;
- (void)leavePhoneStep;

- (void)showCodeStep;
- (void)leaveCodeStep;

// The password step is pushed while TDLib waits for a password. Forgot leads to
// the recovery steps, which stay on the stack until the password state is left.
- (void)showPasswordStepWithHint:(nullable NSString *)hint recoveryEmailPattern:(nullable NSString *)recoveryEmailPattern;
- (void)leavePasswordStep;

@end

NS_ASSUME_NONNULL_END
