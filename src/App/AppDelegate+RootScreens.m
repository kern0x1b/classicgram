#import "AppDelegate+Private.h"
#import "RootViewController.h"
#import "TGAccountManager.h"
#import "TGAlertView.h"
#import "TGChatHistoryCache.h"
#import "TGLaunchTiming.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationManager.h"
#import "TGStrings.h"
#import "TGVisibleAlerts.h"

@implementation AppDelegate (RootScreens)

- (void)showLoadingUI {
	UIViewController *vc = [[UIViewController alloc] init];
	vc.view.backgroundColor = [UIColor colorWithRed:0.87f green:0.89f blue:0.92f alpha:1.0f];

	UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc]
		initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
	spinner.center = CGPointMake(vc.view.bounds.size.width / 2,
		vc.view.bounds.size.height / 2);
	spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
		UIViewAutoresizingFlexibleRightMargin |
		UIViewAutoresizingFlexibleTopMargin |
		UIViewAutoresizingFlexibleBottomMargin;
	[spinner startAnimating];
	[vc.view addSubview:spinner];

	[self.window setRootViewController:vc];
}

- (void)showMainUI {
	if (!self.rootViewController) {
		self.rootViewController = [[RootViewController alloc] init];
	}
	UIViewController *wanted = self.rootViewController;
	if ([wanted isKindOfClass:[RootViewController class]]) {
		UISplitViewController *split = [(RootViewController *)wanted splitLayoutController];
		if (split)
			wanted = split;
	}
	if ([RootViewController isSplitLayoutActive])
		wanted = [self.window.rootViewController isKindOfClass:[UISplitViewController class]]
			? self.window.rootViewController
			: wanted;
	if (self.window.rootViewController != wanted) {
		self.loginCoordinator = nil;
		[self.window setRootViewController:wanted];
		TGMarkLaunchStage(@"root view controller set");
	}
}

- (void)watchAccountSwitching {
	__weak typeof(self) weakSelf = self;
	self.accountDidSwitchObserverToken = [TGAccountDidSwitch observeOnMainQueue:^{
		[[TGChatHistoryCache shared] setAccountScope:
				[TGAccountManager scopeForSlot:[TGAccountManager shared].currentSlot]];
	}];
	self.accountWillSwitchObserverToken = [TGAccountWillSwitch observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf tearDownUIForAccountSwitch];
	}];
}

- (void)tearDownUIForAccountSwitch {
	if (![NSThread isMainThread]) {
		[self performSelectorOnMainThread:@selector(tearDownUIForAccountSwitch)
							   withObject:nil
							waitUntilDone:NO];
		return;
	}
	self.pendingNotificationChatId = 0;
	self.pendingNotificationThreadId = 0;
	TGDismissVisibleAlertsInWindows([UIApplication sharedApplication].windows);
	[[TGNotificationManager shared] discardEverythingForAccountSwitch];
	self.loginCoordinator = nil;
	self.rootViewController = nil;
	[RootViewController forgetSplitLayout];
	[self showLoadingUI];
}

- (void)showMessage:(NSString *)msg {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:msg
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

@end
