#import "TGLoginCoordinator.h"
#import "TGLoginPhoneViewController.h"
#import "TGLoginCodeViewController.h"
#import "TGLoginPasswordViewController.h"
#import "TGLoginRecoveryViewController.h"
#import "TGLoginNewPasswordViewController.h"
#import "TGLoginEmailViewController.h"
#import "TGLoginEmailCodeViewController.h"
#import "TGLoginRegistrationViewController.h"
#import "TGLoginSession.h"
#import "TGLoginViewControllerInternal.h"

@interface TGLoginCoordinator ()

@property (nonatomic, weak) UIWindow *window;
@property (nonatomic, strong, nullable) TGLoginCodeViewController *codeViewController;
@property (nonatomic, strong, nullable) TGLoginPasswordViewController *passwordViewController;
// The password step and the recovery and new-password steps pushed after it.
@property (nonatomic, strong) NSMutableArray *passwordFamilyControllers;
@property (nonatomic, strong, nullable) TGLoginEmailViewController *emailViewController;
@property (nonatomic, strong, nullable) TGLoginEmailCodeViewController *emailCodeViewController;
// The email step and the email code step, which stay together on the stack.
@property (nonatomic, strong) NSMutableArray *emailFamilyControllers;
// The registration step, asking for the first and last name once TDLib is ready for them.
@property (nonatomic, strong, nullable) TGLoginRegistrationViewController *registrationViewController;
@property (nonatomic, strong, readwrite, nullable) TGLoginViewController *loginViewController;
@property (nonatomic, strong, nullable) TGLoginSession *loginSession;
@property (nonatomic, strong, nullable) TGLoginPhoneViewController *phoneViewController;

@end

@implementation TGLoginCoordinator

- (instancetype)initWithWindow:(UIWindow *)window {
	self = [super init];
	if (self)
		_window = window;
	return self;
}

- (void)start {
	if (self.loginViewController)
		return;

	TGLoginSession *session = [[TGLoginSession alloc] init];
	self.loginSession = session;

	TGLoginViewController *loginVC = [[TGLoginViewController alloc] init];
	[loginVC adoptLoginSession:session];
	loginVC.cancellable = self.cancellable;
	self.loginViewController = loginVC;

	__weak typeof(self) weakSelf = self;
	loginVC.onCancelled = ^{
		typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf.onCancelled)
			strongSelf.onCancelled();
	};
	loginVC.onPhoneSubmitted = ^(NSString *phoneNumber) {
		typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf.onPhoneSubmitted)
			strongSelf.onPhoneSubmitted(phoneNumber);
	};
	loginVC.onCodeSubmitted = ^(NSString *code) {
		typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf.onCodeSubmitted)
			strongSelf.onCodeSubmitted(code);
	};
	loginVC.onPasswordSubmitted = ^(NSString *password) {
		typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf.onPasswordSubmitted)
			strongSelf.onPasswordSubmitted(password);
	};

	UINavigationController *nav =
		[[UINavigationController alloc] initWithRootViewController:loginVC];
	[self.window setRootViewController:nav];
	[self showPhoneStep];
}

- (void)showPhoneStep {
	if (self.phoneViewController != nil || self.loginSession == nil)
		return;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;

	TGLoginPhoneViewController *phone = [[TGLoginPhoneViewController alloc] initWithSession:self.loginSession];
	phone.cancellable = self.cancellable;
	__weak typeof(self) weakSelf = self;
	phone.onCancelled = ^{
		typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf.onCancelled)
			strongSelf.onCancelled();
	};
	self.phoneViewController = phone;
	[nav pushViewController:phone animated:NO];
}

- (void)leavePhoneStep {
	TGLoginPhoneViewController *phone = self.phoneViewController;
	if (phone == nil)
		return;
	self.phoneViewController = nil;
	UINavigationController *nav = phone.navigationController;
	if (nav.topViewController == phone) {
		[nav popViewControllerAnimated:YES];
		return;
	}
	NSMutableArray *stack = [nav.viewControllers mutableCopy];
	[stack removeObject:phone];
	[nav setViewControllers:stack animated:NO];
}

- (void)showCodeStep {
	if (self.codeViewController != nil || self.loginSession == nil)
		return;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;

	TGLoginCodeViewController *code = [[TGLoginCodeViewController alloc] initWithSession:self.loginSession];
	__weak typeof(self) weakSelf = self;
	code.onBack = ^{
		[weakSelf leaveCodeStep];
	};
	self.codeViewController = code;
	[nav pushViewController:code animated:NO];
}

- (void)leaveCodeStep {
	TGLoginCodeViewController *code = self.codeViewController;
	if (code == nil)
		return;
	self.codeViewController = nil;
	UINavigationController *nav = code.navigationController;
	if (nav.topViewController == code) {
		[nav popViewControllerAnimated:YES];
		return;
	}
	NSMutableArray *stack = [nav.viewControllers mutableCopy];
	[stack removeObject:code];
	[nav setViewControllers:stack animated:NO];
}

- (void)showPasswordStepWithHint:(NSString *)hint recoveryEmailPattern:(NSString *)recoveryEmailPattern {
	if (self.passwordViewController != nil || self.loginSession == nil)
		return;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;

	self.loginSession.passwordHint = hint;
	self.loginSession.recoveryEmailPattern = recoveryEmailPattern;
	if (self.passwordFamilyControllers == nil)
		self.passwordFamilyControllers = [NSMutableArray array];

	TGLoginPasswordViewController *password = [[TGLoginPasswordViewController alloc] initWithSession:self.loginSession];
	__weak typeof(self) weakSelf = self;
	password.onBack = ^{
		[weakSelf leavePasswordStep];
	};
	password.onRecovery = ^{
		[weakSelf showRecoveryStep];
	};
	password.onAccountDeleted = ^{
		[weakSelf leavePasswordStep];
	};
	self.passwordViewController = password;
	[self.passwordFamilyControllers addObject:password];
	[nav pushViewController:password animated:NO];
}

- (void)showRecoveryStep {
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]] || self.loginSession == nil)
		return;

	TGLoginRecoveryViewController *recovery = [[TGLoginRecoveryViewController alloc] initWithSession:self.loginSession];
	__weak typeof(self) weakSelf = self;
	__weak TGLoginRecoveryViewController *weakRecovery = recovery;
	recovery.onBack = ^{
		[weakSelf removePasswordFamilyController:weakRecovery];
	};
	recovery.onVerified = ^{
		[weakSelf showNewPasswordStep:TGLoginStepNewPassword];
	};
	[self.passwordFamilyControllers addObject:recovery];
	[nav pushViewController:recovery animated:NO];
}

- (void)showNewPasswordStep:(TGLoginStep)step {
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]] || self.loginSession == nil)
		return;

	TGLoginNewPasswordViewController *newPassword = [[TGLoginNewPasswordViewController alloc] initWithSession:self.loginSession step:step];
	__weak typeof(self) weakSelf = self;
	__weak TGLoginNewPasswordViewController *weakNewPassword = newPassword;
	newPassword.onBack = ^{
		[weakSelf removePasswordFamilyController:weakNewPassword];
	};
	newPassword.onNext = ^{
		[weakSelf showNewPasswordStep:[TGLoginSession newPasswordStepAfter:step]];
	};
	[self.passwordFamilyControllers addObject:newPassword];
	[nav pushViewController:newPassword animated:NO];
}

// Takes one step off the stack: the top one is popped, any other is removed.
- (void)removePasswordFamilyController:(UIViewController *)controller {
	if (controller == nil)
		return;
	[self.passwordFamilyControllers removeObject:controller];
	if (controller == self.passwordViewController)
		self.passwordViewController = nil;
	UINavigationController *nav = controller.navigationController;
	if (nav.topViewController == controller) {
		[nav popViewControllerAnimated:YES];
		return;
	}
	NSMutableArray *stack = [nav.viewControllers mutableCopy];
	[stack removeObject:controller];
	[nav setViewControllers:stack animated:NO];
}

// Takes the password step and the steps after it off the stack, as the states
// after the password step require.
- (void)leavePasswordStep {
	if (self.passwordViewController == nil)
		return;
	NSArray *family = [self.passwordFamilyControllers copy];
	[self.passwordFamilyControllers removeAllObjects];
	self.passwordViewController = nil;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;
	NSMutableArray *stack = [nav.viewControllers mutableCopy];
	[stack removeObjectsInArray:family];
	[nav setViewControllers:stack animated:NO];
}

- (void)showEmailStep {
	// TDLib is back at the address, so a code screen left over from a reset goes.
	if (self.emailCodeViewController != nil)
		[self removeEmailFamilyController:self.emailCodeViewController];
	if (self.emailViewController != nil || self.loginSession == nil)
		return;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;

	if (self.emailFamilyControllers == nil)
		self.emailFamilyControllers = [NSMutableArray array];
	TGLoginEmailViewController *email = [[TGLoginEmailViewController alloc] initWithSession:self.loginSession];
	__weak typeof(self) weakSelf = self;
	email.onBack = ^{
		[weakSelf leaveEmailFamily];
		[weakSelf showPhoneStep];
	};
	email.onCodeRequested = ^{
		[weakSelf showEmailCodeStep:weakSelf.loginSession.emailPattern];
	};
	self.emailViewController = email;
	[self.emailFamilyControllers addObject:email];
	[nav pushViewController:email animated:NO];
}

- (void)showEmailCodeStep:(NSString *)pattern {
	if (self.emailCodeViewController != nil || self.loginSession == nil)
		return;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;

	if (self.emailFamilyControllers == nil)
		self.emailFamilyControllers = [NSMutableArray array];
	TGLoginEmailCodeViewController *code = [[TGLoginEmailCodeViewController alloc] initWithSession:self.loginSession pattern:pattern];
	__weak typeof(self) weakSelf = self;
	__weak TGLoginEmailCodeViewController *weakCode = code;
	code.onBack = ^{
		[weakSelf removeEmailFamilyController:weakCode];
		[weakSelf showEmailStep];
	};
	code.onResetToEmail = ^{
		[weakSelf removeEmailFamilyController:weakCode];
		[weakSelf showEmailStep];
	};
	self.emailCodeViewController = code;
	[self.emailFamilyControllers addObject:code];
	[nav pushViewController:code animated:NO];
}

// Takes one email step off the stack: the top one is popped, any other removed.
- (void)removeEmailFamilyController:(UIViewController *)controller {
	if (controller == nil)
		return;
	[self.emailFamilyControllers removeObject:controller];
	if (controller == self.emailCodeViewController)
		self.emailCodeViewController = nil;
	if (controller == self.emailViewController)
		self.emailViewController = nil;
	UINavigationController *nav = controller.navigationController;
	if (nav.topViewController == controller) {
		[nav popViewControllerAnimated:YES];
		return;
	}
	NSMutableArray *stack = [nav.viewControllers mutableCopy];
	[stack removeObject:controller];
	[nav setViewControllers:stack animated:NO];
}

// Takes the email steps off the stack once TDLib has moved past them.
- (void)leaveEmailFamily {
	if (self.emailViewController == nil && self.emailCodeViewController == nil)
		return;
	NSArray *family = [self.emailFamilyControllers copy];
	[self.emailFamilyControllers removeAllObjects];
	self.emailViewController = nil;
	self.emailCodeViewController = nil;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;
	NSMutableArray *stack = [nav.viewControllers mutableCopy];
	[stack removeObjectsInArray:family];
	[nav setViewControllers:stack animated:NO];
}

- (void)showRegistrationStep {
	if (self.registrationViewController != nil || self.loginSession == nil)
		return;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;

	TGLoginRegistrationViewController *registration = [[TGLoginRegistrationViewController alloc] initWithSession:self.loginSession];
	__weak typeof(self) weakSelf = self;
	registration.onBack = ^{
		[weakSelf leaveRegistrationStep];
		[weakSelf showPhoneStep];
	};
	self.registrationViewController = registration;
	[nav pushViewController:registration animated:NO];
}

// Takes the registration step off the stack once TDLib has moved past it.
- (void)leaveRegistrationStep {
	TGLoginRegistrationViewController *registration = self.registrationViewController;
	if (registration == nil)
		return;
	self.registrationViewController = nil;
	UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
	if (![nav isKindOfClass:[UINavigationController class]])
		return;
	NSMutableArray *stack = [nav.viewControllers mutableCopy];
	[stack removeObject:registration];
	[nav setViewControllers:stack animated:NO];
}

- (void)finish {
	self.registrationViewController = nil;
	self.emailViewController = nil;
	self.emailCodeViewController = nil;
	[self.emailFamilyControllers removeAllObjects];
	self.passwordViewController = nil;
	[self.passwordFamilyControllers removeAllObjects];
	self.codeViewController = nil;
	self.phoneViewController = nil;
	self.loginSession = nil;
	self.loginViewController = nil;
}

@end
