#import <UIKit/UIKit.h>
#import "TGCoordinator.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGLoginCoordinator : TGCoordinator

@property (nonatomic, assign) BOOL cancellable;
@property (nonatomic, copy, nullable) void (^onCancelled)(void);

- (instancetype)initWithWindow:(UIWindow *)window;
- (void)start;
- (void)finish;

- (void)showPhoneStep;

- (void)showCodeStep;
- (void)leaveCodeStep;

- (void)showPasswordStepWithHint:(nullable NSString *)hint recoveryEmailPattern:(nullable NSString *)recoveryEmailPattern;
- (void)leavePasswordStep;

- (void)showEmailStep;
- (void)showEmailCodeStep:(nullable NSString *)pattern;
- (void)leaveEmailFamily;
- (void)showRegistrationStep;
- (void)leaveRegistrationStep;

@end

NS_ASSUME_NONNULL_END
