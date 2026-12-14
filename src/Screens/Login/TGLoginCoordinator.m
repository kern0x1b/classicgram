#import "TGLoginCoordinator.h"
#import "TGLoginPhoneViewController.h"
#import "TGLoginViewControllerInternal.h"

@interface TGLoginCoordinator ()

@property (nonatomic, weak) UIWindow *window;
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

- (void)finish {
	self.phoneViewController = nil;
	self.loginSession = nil;
	self.loginViewController = nil;
}

@end
