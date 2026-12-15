#import "TGAppCoordinator.h"
#import "TGAccountManager.h"
#import "TGAppCacheCoordinator.h"
#import "TGAuthState.h"
#import "TGChatCellWidths.h"
#import "TGChatDerivation.h"
#import "TGChatHistoryCache.h"
#import "TGChatListHelpers.h"
#import "TGChatService.h"
#import "TGChatViewController.h"
#import "TGClient.h"
#import "TGDiskCache.h"
#import "TGEmoji.h"
#import "TGFloodWaitText.h"
#import "TGIcons.h"
#import "TGInAppBannerView.h"
#import "TGLaunchScreenChoice.h"
#import "TGLaunchSnapshot.h"
#import "TGLaunchTiming.h"
#import "TGLocalization.h"
#import "TGLoginCoordinator.h"
#import "TGLoginService.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationManager.h"
#import "TGPasscodeLock.h"
#import "TGPasscodeLockPresenter.h"
#import "TGPreferences.h"
#import "TGSettingsService.h"
#import "TGStrings.h"
#import "TGTabBar.h"
#import "TGTopicsViewController.h"
#import "TGVisiblePanels.h"
#import "RootViewController.h"
#import "TDLib.h"

@interface TGAppCoordinator ()

@property (nonatomic, assign, readwrite) BOOL chatListWillLayOut;
@property (nonatomic, strong) TGLoginCoordinator *loginCoordinator;
@property (nonatomic, assign) TGAuthState knownAuthState;
@property (nonatomic, assign) int64_t pendingNotificationChatId;
@property (nonatomic, assign) int64_t pendingNotificationThreadId;
@property (nonatomic, strong) id authStateObserverToken;
@property (nonatomic, strong) id clientErrorObserverToken;
@property (nonatomic, strong) id accountWillSwitchObserverToken;
@property (nonatomic, strong) id accountDidSwitchObserverToken;
@property (nonatomic, strong) id passcodeUnlockObserverToken;
@property (nonatomic, strong) id notificationBannerObserverToken;
@property (nonatomic, strong) id floodWaitObserverToken;
@property (nonatomic, strong) TGAlertView *floodWaitAlert;

@end

@implementation TGAppCoordinator

- (instancetype)initWithWindow:(UIWindow *)window {
	self = [super init];
	if (self)
		_window = window;
	return self;
}

- (void)dealloc {
	NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
	if (self.authStateObserverToken)
		[center removeObserver:self.authStateObserverToken];
	if (self.clientErrorObserverToken)
		[center removeObserver:self.clientErrorObserverToken];
	if (self.passcodeUnlockObserverToken)
		[center removeObserver:self.passcodeUnlockObserverToken];
	if (self.notificationBannerObserverToken)
		[center removeObserver:self.notificationBannerObserverToken];
	if (self.accountWillSwitchObserverToken)
		[center removeObserver:self.accountWillSwitchObserverToken];
	if (self.accountDidSwitchObserverToken)
		[center removeObserver:self.accountDidSwitchObserverToken];
	if (self.floodWaitObserverToken)
		[center removeObserver:self.floodWaitObserverToken];
}

- (void)start {
	[self showLaunchScreen];
}

- (void)observeAppEvents {
	[[TGPasscodeLock shared] prefetchRecordInBackground];
	[TGPasscodeLockPresenter startWithMainWindow:self.window];
	TGInstallAppCacheCoordinator();
	[TGClient shared].isTrackingUserInteraction = ^BOOL {
		return [[[NSRunLoop mainRunLoop] currentMode] isEqualToString:UITrackingRunLoopMode];
	};
	[self watchAccountSwitching];
	__weak typeof(self) weakSelf = self;
	self.floodWaitObserverToken = [TGClientFloodWait
		observeObject:nil
				queue:[NSOperationQueue mainQueue]
				block:^(TGClientFloodWaitPayload *payload) {
					TGAppCoordinator *strongSelf = weakSelf;
					NSString *text = TGFloodWaitNoticeText(payload.seconds);
					if (!text.length || strongSelf.floodWaitAlert)
						return;
					TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_Error_TooManyAttemptsTitle()
																	message:text
														  cancelButtonTitle:TGStr_Common_OK()
															 okButtonTitle:nil
															completionBlock:^(bool okButtonPressed) {
																weakSelf.floodWaitAlert = nil;
															}];
					strongSelf.floodWaitAlert = alert;
					[alert show];
				}];
	self.passcodeUnlockObserverToken = [TGPasscodeLockDidUnlock observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf openPendingNotificationChat];
	}];
	self.notificationBannerObserverToken = [TGNotificationManagerDidRequestBanner
		observe:^(TGNotificationManagerDidRequestBannerPayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf notificationManagerDidRequestBanner:payload];
		}];
	self.authStateObserverToken = [TGAuthStateDidChange
		observeOnMainQueue:^(TGAuthStateDidChangePayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf applyAuthState:(TGAuthState)payload.authState];
		}];
	self.clientErrorObserverToken = [TGClientError observeOnMainQueue:^(TGClientErrorPayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *msg = payload.message;
		[strongSelf.loginCoordinator.loginViewController setBusy:NO];
		if (payload.resetsLocalData)
			[strongSelf confirmResetLocalDataWithTitle:payload.title message:msg];
		else if ([TGClient shared].databaseKeyFailure != TGDatabaseEncryptionKeyErrorNone)
			[strongSelf showDatabaseKeyFailureWithMessage:msg];
		else
			[strongSelf showErrorWithTitle:payload.title message:msg];
	}];
}

- (void)applicationDidFinishLaunching {
	[[TGPasscodeLock shared] applicationDidFinishLaunching];
}

- (void)applicationWillResignActive {
	[[TGPasscodeLock shared] applicationWillResignActive];
}

- (void)applicationDidEnterBackground {
	[[TGPasscodeLock shared] applicationDidEnterBackground];
}

- (void)applicationWillEnterForeground {
	[[TGPasscodeLock shared] applicationWillEnterForeground];
}

- (void)applicationDidBecomeActive {
	[[TGPasscodeLock shared] applicationDidBecomeActive];
}

- (void)showLaunchScreen {
	if ([TGAccountManager shared].slotError) {
		[self showAccountSlotErrorUI];
		return;
	}
	[TGLocalization shared];
	self.knownAuthState = [TGSettingsService authState];
	BOOL wasSignedIn = [TGPreferences wasSignedIn];
	TGLaunchScreen launchScreen = TGLaunchScreenForAuthState(self.knownAuthState, wasSignedIn);
	self.chatListWillLayOut = launchScreen == TGLaunchScreenMain;
	switch (launchScreen) {
		case TGLaunchScreenMain:
			[TGChatService loadCachedChats];
			TGMarkLaunchStage(@"snapshot loaded");
			TGChatListPrefetchFirstAvatars([TGSettingsService chats]);
			TGChatCellWidthsLoad(TGEmojiTextSizeUncached);
			[self showMainUI];
			break;
		case TGLaunchScreenLogin:
			[self showLoginUI];
			break;
		case TGLaunchScreenLoading:
			[self showLoadingUI];
			break;
	}
}

- (void)applyKnownAuthState {
	if (self.knownAuthState != TGAuthStateUnknown)
		[self applyAuthState:self.knownAuthState];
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
	TGVisiblePanelsCloseAll();
[[TGNotificationManager shared] discardEverythingForAccountSwitch];
	[self endLoginFlow];
	self.rootViewController = nil;
	[RootViewController forgetSplitLayout];
	[self showLoadingUI];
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
			[self openPendingNotificationChat];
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
	[self showLaunchScreen];
	[self applyKnownAuthState];
	[TGAccountSlotRecovered postObject:self waitsForFirstLayout:self.chatListWillLayOut];
}

- (void)showLoginUI {
	if (self.loginCoordinator)
		return;
	TGVisiblePanelsCloseAll();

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

	[self.childCoordinators addObject:coordinator];
	self.loginCoordinator = coordinator;
	[coordinator start];
	self.rootViewController = nil;
}

- (void)endLoginFlow {
	if (self.loginCoordinator)
		[self.childCoordinators removeObject:self.loginCoordinator];
	self.loginCoordinator = nil;
}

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
		[self endLoginFlow];
		[self.window setRootViewController:wanted];
		TGMarkLaunchStage(@"root view controller set");
	}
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

- (void)confirmResetLocalDataWithTitle:(NSString *)title message:(NSString *)msg {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:msg cancelButtonTitle:TGStr_Common_Cancel()
										  otherButtonTitles:@[ TGStr_Login_ResetLocalData() ] completionBlock:^(bool okButtonPressed) {
											  if (okButtonPressed)
												  [TGSettingsService resetLocalDatabaseAfterRejectedKey];
										  }];
	alert.destructive = YES;
	[alert show];
}

- (void)showErrorWithTitle:(NSString *)title message:(NSString *)msg {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:title
						 message:msg
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)notePendingNotificationChatId:(int64_t)chatId threadId:(int64_t)threadId {
	self.pendingNotificationChatId = chatId;
	self.pendingNotificationThreadId = threadId;
}

- (void)notificationManagerDidRequestBanner:(TGNotificationManagerDidRequestBannerPayload *)payload {
	UIView *host = self.window.rootViewController.view;
	if (!host)
		return;
	int64_t chatId = payload.chatId;
	__weak typeof(self) weakSelf = self;
	[TGInAppBannerView showInView:host title:payload.title body:payload.body onTap:^{
		if (chatId)
			[weakSelf openChatFromNotification:chatId];
	}];
}

- (void)openPendingNotificationChat {
	if (!self.pendingNotificationChatId)
		return;
	if ([[TGPasscodeLock shared] isLocked])
		return;
	int64_t chatId = self.pendingNotificationChatId;
	int64_t threadId = self.pendingNotificationThreadId;
	self.pendingNotificationChatId = 0;
	self.pendingNotificationThreadId = 0;
	[self openChatFromNotification:chatId focusMessageId:0 threadId:threadId];
}

- (void)openChatFromNotification:(int64_t)chatId {
	[self openChatFromNotification:chatId focusMessageId:0 threadId:0];
}

- (void)openChatFromNotification:(int64_t)chatId focusMessageId:(int64_t)messageId {
	[self openChatFromNotification:chatId focusMessageId:messageId threadId:0];
}

- (void)openChatFromNotification:(int64_t)chatId
				  focusMessageId:(int64_t)messageId
						threadId:(int64_t)threadId {
	if (!chatId)
		return;
	if ([[TGPasscodeLock shared] isLocked]) {
		self.pendingNotificationChatId = chatId;
		self.pendingNotificationThreadId = threadId;
		return;
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		UITabBarController *tabs = (UITabBarController *)self.rootViewController;
		if (![tabs isKindOfClass:UITabBarController.class] || tabs.viewControllers.count < 2) {
			self.pendingNotificationChatId = chatId;
			self.pendingNotificationThreadId = threadId;
			return;
		}

		TDChat *found = [TGChatService chatInfoForId:chatId];

		tabs.selectedIndex = kTabIndexChats;
		UINavigationController *nc = tabs.viewControllers[kTabIndexChats];
		[nc popToRootViewControllerAnimated:NO];

		if ([TGChatService isForumChat:found] && !threadId) {
			TGTopicsViewController *topics = [[TGTopicsViewController alloc] init];
			topics.chatId = chatId;
			topics.chatTitle = found.title;
			if (![RootViewController presentInDetail:topics])
				[nc pushViewController:topics animated:NO];
		} else {
			TGChatViewController *vc = [[TGChatViewController alloc] init];
			vc.chatId = chatId;
			vc.chatTitle = found.title.length ? found.title : TGStr_ChatList_UnnamedChat();
			vc.group = TGChatIsGroup(found);
			vc.focusMessageId = messageId;
			vc.threadId = threadId;
			if (![RootViewController presentInDetail:vc])
				[nc pushViewController:vc animated:NO];
		}

		[[TGNotificationManager shared] clearNotificationsForChat:chatId];
	});
}

@end
