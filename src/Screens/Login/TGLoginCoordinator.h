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

- (void)showPasswordStepWithHint:(nullable NSString *)hint recoveryEmailPattern:(nullable NSString *)recoveryEmailPattern;
- (void)leavePasswordStep;

// The email address step, and the email code step once a code has been sent.
// Both are taken off once TDLib moves past them.
- (void)showEmailStep;
- (void)showEmailCodeStep:(nullable NSString *)pattern;
- (void)leaveEmailFamily;

@end

NS_ASSUME_NONNULL_END
