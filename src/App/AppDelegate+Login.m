#import "AppDelegate+Private.h"
#import "TGAccountManager.h"
#import "TGAlertView.h"
#import "TGChatHistoryCache.h"
#import "TGClient.h"
#import "TGDiskCache.h"
#import "TGIcons.h"
#import "TGLaunchSnapshot.h"
#import "TGLocalization.h"
#import "TGLoginService.h"
#import "TGNotificationManager.h"
#import "TGSettingsService.h"
#import "TGStrings.h"
#import "TGVisibleAlerts.h"

@implementation AppDelegate (Login)

- (void)showAccountSlotErrorUI {
	UIViewController *controller = [[UIViewController alloc] init];
	controller.view.backgroundColor = [UIColor whiteColor];
	CGFloat width = CGRectGetWidth(self.window.bounds) - 48.0f;
	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(24.0f, 120.0f, width, 120.0f)];
	label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	label.backgroundColor = [UIColor clearColor];
	label.numberOfLines = 0;
	label.textAlignment = NSTextAlignmentCenter;
	label.text = TGStr_Account_SlotInvalid();
	[controller.view addSubview:label];
	UIButton *button = [TGIcons actionButtonWithTitle:TGStr_Account_ResetSelection()
		kind:TGActionButtonKindNeutral
		target:self
		action:@selector(resetAccountSlotSelection)];
	button.frame = CGRectMake(24.0f, 260.0f, width, 44.0f);
	button.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[controller.view addSubview:button];
	self.window.rootViewController = controller;
	[self.window makeKeyAndVisible];
}

- (void)resetAccountSlotSelection {
	if (![[TGAccountManager shared] recoverSlotSelection])
		return;
	[self continueLaunchAfterSlotRecovery];
}

- (void)continueLaunchAfterSlotRecovery {
	TGAccountManager *accounts = [TGAccountManager shared];
	[accounts prepareForLaunch];
	[[TGChatHistoryCache shared] setAccountScope:[TGAccountManager scopeForSlot:accounts.currentSlot]];
	[TGDiskCache releaseDatabaseProtectionAtPath:[TGDiskCache databaseDirectory]];
	self.window.rootViewController = nil;
	self.window = nil;
	[self buildWindowAndInitialUI];
	if (self.safeMode)
		self.tdlibStartDeferred = YES;
	else
		[self scheduleTDLibStart];
}

- (void)applyAuthState:(TGAuthState)state {
	TGClient *tg = [TGClient shared];
	NSLog(@"TDLIB AUTH: state %d", (int)state);

	if (state == TGAuthStateWaitPhoneNumber || state == TGAuthStateLoggingOut)
		[TGLaunchSnapshot restoreShippedImage:@"signed out"];

	if (state == TGAuthStateWaitPhoneNumber && [[TGAccountManager shared] handleLogOutOfCurrentAccount])
		return;

	switch (state) {
		case TGAuthStateWaitPhoneNumber:
			[self showLoginUI];
			[self.loginCoordinator.loginViewController setBusy:NO];
			break;
		case TGAuthStateWaitCode:
			[self showLoginUI];
			[self.loginCoordinator.loginViewController showCodeStepWithPhoneNumber:self.currentPhoneNumber];
			break;
		case TGAuthStateWaitEmailAddress:
			[self showLoginUI];
			[self.loginCoordinator.loginViewController showEmailStep];
			break;
		case TGAuthStateWaitEmailCode:
			[self showLoginUI];
			[self.loginCoordinator.loginViewController showEmailCodeStepWithPattern:tg.pendingEmailAddressPattern];
			break;
		case TGAuthStateWaitPassword:
			[self showLoginUI];
			[self.loginCoordinator.loginViewController showPasswordStepWithHint:tg.pendingPasswordHint recoveryEmailPattern:tg.pendingRecoveryEmailPattern];
			break;
		case TGAuthStateWaitRegistration:
			[self showLoginUI];
			[self.loginCoordinator.loginViewController showRegistrationStep];
			break;
		case TGAuthStateReady:
			NSLog(@"TDLIB AUTH: READY");
			[self.loginCoordinator.loginViewController setBusy:NO];
			[self showMainUI];
			[[TGNotificationManager shared] start];
			[self adoptSystemLanguagePackIfNeeded];
			if (self.pendingNotificationChatId) {
				int64_t pending = self.pendingNotificationChatId;
				int64_t pendingThread = self.pendingNotificationThreadId;
				self.pendingNotificationChatId = 0;
				self.pendingNotificationThreadId = 0;
				[self openChatFromNotification:pending focusMessageId:0 threadId:pendingThread];
			}
			break;
		case TGAuthStateClosed:
		case TGAuthStateLoggingOut:
			[self showLoginUI];
			break;
		case TGAuthStateUnknown:
			break;
	}
}

- (void)adoptSystemLanguagePackIfNeeded {
	TGLocalization *localization = [TGLocalization shared];
	if (![localization wantsSystemLanguagePack])
		return;
	NSString *packId = [localization systemLanguagePackId];
	if (!packId.length)
		return;
	[localization rememberSystemLanguagePackAttempt];
	[TGSettingsService applyLanguagePack:packId
							  completion:^(BOOL success, BOOL packNotFound) {
								  NSLog(@"language pack %@ for the system language: %@",
									  packId,
									  success ? @"installed"
											  : (packNotFound ? @"not offered by the server"
															  : @"could not be fetched"));
							  }];
}

- (void)showDatabaseKeyFailureWithMessage:(NSString *)message {
	UIViewController *vc = [[UIViewController alloc] init];
	vc.view.backgroundColor = [UIColor colorWithRed:0.87f green:0.89f blue:0.92f alpha:1.0f];
	CGRect bounds = self.window.bounds;
	CGFloat width = bounds.size.width;
	CGFloat midY = bounds.size.height / 2;

	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(20, midY - 90, width - 40, 80)];
	label.backgroundColor = [UIColor clearColor];
	label.textColor = [UIColor darkGrayColor];
	label.font = [UIFont systemFontOfSize:15];
	label.textAlignment = NSTextAlignmentCenter;
	label.numberOfLines = 0;
	label.text = message;
	label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin |
		UIViewAutoresizingFlexibleBottomMargin;
	[vc.view addSubview:label];

	UIButton *retry = [TGIcons actionButtonWithTitle:TGStr_Common_Retry() kind:TGActionButtonKindPositive
		target:self action:@selector(databaseKeyRetryTapped)];
	retry.frame = CGRectMake((width - 200) / 2, midY, 200, 44);
	retry.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
		UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	[vc.view addSubview:retry];

	if ([TGAccountManager shared].addingAccount) {
		UIButton *back = [TGIcons actionButtonWithTitle:TGStr_Common_Back() kind:TGActionButtonKindNeutral
			target:self action:@selector(databaseKeyBackTapped)];
		back.frame = CGRectMake((width - 200) / 2, midY + 56, 200, 44);
		back.autoresizingMask = retry.autoresizingMask;
		[vc.view addSubview:back];
	}

	[self.window setRootViewController:vc];
}

- (void)databaseKeyRetryTapped {
	[self showLoadingUI];
	[[TGClient shared] retryDatabaseKeyAccess];
}

- (void)databaseKeyBackTapped {
	[[TGAccountManager shared] cancelAddingAccount];
}

- (void)showLoginUI {
	if (self.loginCoordinator)
		return;
	TGDismissVisibleAlertsInWindows([UIApplication sharedApplication].windows);

	TGLoginCoordinator *coordinator = [[TGLoginCoordinator alloc] initWithWindow:self.window];
	coordinator.cancellable = [TGAccountManager shared].addingAccount;

	__weak typeof(self) weakSelf = self;
	coordinator.onCancelled = ^{
		[[TGAccountManager shared] cancelAddingAccount];
	};
	coordinator.onPhoneSubmitted = ^(NSString *phoneNumber) {
		weakSelf.currentPhoneNumber = phoneNumber;
		[TGLoginService sendPhoneNumber:phoneNumber];
	};
	coordinator.onCodeSubmitted = ^(NSString *code) {
		[TGLoginService checkAuthenticationCode:code completion:nil];
	};
	coordinator.onPasswordSubmitted = ^(NSString *password) {
		[TGLoginService checkAuthenticationPassword:password completion:nil];
	};

	self.loginCoordinator = coordinator;
	[coordinator start];
	self.rootViewController = nil;
}

- (void)confirmResetLocalDataWithMessage:(NSString *)msg {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@"" message:msg cancelButtonTitle:TGStr_Common_Cancel()
										  otherButtonTitles:@[ TGStr_Login_ResetLocalData() ] completionBlock:^(bool okButtonPressed) {
											  if (okButtonPressed)
												  [TGSettingsService resetLocalDatabaseAfterRejectedKey];
										  }];
	[alert show];
}

@end
