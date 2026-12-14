#import "AppDelegate+Private.h"
#import "RootViewController.h"
#import "TGAccountManager.h"
#import "TGAppLog.h"
#import "TGBackgroundSession.h"
#import "TGBackgroundSuspension.h"
#import "TGChatCell.h"
#import "TGChatCellWidths.h"
#import "TGChatHistoryCache.h"
#import "TGChatListHelpers.h"
#import "TGChatService.h"
#import "TGDecodeFault.h"
#import "TGDiskCache.h"
#import "TGHacks.h"
#import "TGIcons.h"
#import "TGIncomingCallRouter.h"
#import "TGLaunchSafety.h"
#import "TGLaunchScreenChoice.h"
#import "TGLaunchSnapshot.h"
#import "TGLaunchTiming.h"
#import "TGLocalization.h"
#import "TGMainThreadWatchdog.h"
#import "TGMemorySampler.h"
#import "TGMusicPlayer.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationManager.h"
#import "TGPasscodeLock.h"
#import "TGPreferenceFaultNotice.h"
#import "TGPreferences.h"
#import "TGReachabilityMonitor.h"
#import "TGRemoteImageView.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGTableKit.h"
#import "TGTableKitEnvironment.h"

@implementation AppDelegate

- (void)dealloc {
	if (self.authStateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.authStateObserverToken];
	if (self.clientErrorObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.clientErrorObserverToken];
	if (self.floodWaitObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.floodWaitObserverToken];
	if (self.passcodeUnlockObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.passcodeUnlockObserverToken];
	if (self.notificationManagerOpenChatObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.notificationManagerOpenChatObserverToken];
	if (self.accountWillSwitchObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.accountWillSwitchObserverToken];
	if (self.accountDidSwitchObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.accountDidSwitchObserverToken];
}

- (void)buildWindowAndInitialUI {
	if (self.window)
		return;
	self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
	TGMarkLaunchStage(@"window created");
	if ([TGAccountManager shared].slotError) {
		[self showAccountSlotErrorUI];
		return;
	}
	[TGLocalization shared];
	TGAuthState knownState = [TGSettingsService authState];
	BOOL wasSignedIn = [TGPreferences wasSignedIn];
	TGLaunchScreen launchScreen = TGLaunchScreenForAuthState(knownState, wasSignedIn);
	self.chatListWillLayOut = launchScreen == TGLaunchScreenMain;	switch (launchScreen) {
		case TGLaunchScreenMain:
			[TGChatService loadCachedChats];
			TGMarkLaunchStage(@"snapshot loaded");
			TGChatListPrefetchFirstAvatars([TGSettingsService chats]);
			TGChatCellWidthsLoad();
			[self showMainUI];
			break;
		case TGLaunchScreenLogin:
			[self showLoginUI];
			break;
		case TGLaunchScreenLoading:
			[self showLoadingUI];
			break;
	}
	[self.window makeKeyAndVisible];
	TGMarkFirstFrame(@"FIRST FRAME");
	self.deferredUIBuild = NO;
	if (!self.chatListWillLayOut)
		[self startTDLibAfterFirstLayout];
	if (knownState != TGAuthStateUnknown) {
		[self applyAuthState:knownState];
	}
}

- (BOOL)application:(UIApplication *)application
	didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	TGMarkLaunchStage(@"didFinishLaunching");
	[TGDecodeFault persistInCachesDirectory];
	[TGTableKit setEnvironment:[[TGTableKitEnvironment alloc] init]];
	[TGPreferenceFaultNotice setPresenter:^BOOL(NSString *text) {
		UIView *host = [UIApplication sharedApplication].keyWindow.rootViewController.view;
		if (!host)
			return NO;
		[TGSnackbar showInView:host text:text seconds:3 onCommit:nil];
		return YES;
	}];
	[[TGPasscodeLock shared] prefetchRecordInBackground];
	TGInstallCrashLogging();
	BOOL isBackgroundLaunch = application.applicationState == UIApplicationStateBackground;
	self.safeMode = TGShouldEnterSafeMode();
	if (self.safeMode)
		NSLog(@"SAFE MODE: %lu unclean launches inside %.0fs - TDLib will not open "
			   "until the app is on screen and background delivery stays off",
			(unsigned long)kUncleanLaunchLimit, kUncleanLaunchWindow);
	if (!isBackgroundLaunch)
		TGNoteUncleanLaunch();
	[[TGBackgroundSession shared] applicationDidFinishLaunching:application];
	[[TGReachabilityMonitor shared] start];
	TGStartMemorySamplerIfRequested();
#if defined(TG_INTERNAL_BUILD)
	TGMainThreadWatchdogInstall(TGMainThreadWatchdogThreshold, ^{
		TGLogMainStack();
	});
#endif
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		TGWarmDialogListImages();
		TGWarmChatCellImages();
	});
	[TGHacks hackSetAnimationDuration];
	NSString *cache = [NSSearchPathForDirectoriesInDomains(
		NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];

	NSLog(@"start...");
	TGWatchForIncomingCalls();

	self.syncData = [[NSOperationQueue alloc] init];
	self.syncData.maxConcurrentOperationCount = 2;

	for (NSString *name in @[ @"s", @"peer", @"images", @"files", @"docThumbs" ]) {
		NSString *path = [cache stringByAppendingPathComponent:name];
		[NSFileManager.defaultManager createDirectoryAtPath:path
								withIntermediateDirectories:YES
												 attributes:nil
													  error:NULL];
		if ([name isEqualToString:@"s"])
			self.smallPhotoCache = path;
		else if ([name isEqualToString:@"peer"])
			self.peerPhotoCache = path;
		else if ([name isEqualToString:@"images"])
			self.imagesCache = path;
		else if ([name isEqualToString:@"files"])
			self.filesCache = path;
		else
			self.thumbDocCache = path;
	}
	self.showNotifications = [TGPreferences showNotifications];

	[[NSFileManager defaultManager] changeCurrentDirectoryPath:
			[[NSBundle mainBundle] bundlePath]];
	TGAccountManager *accounts = [TGAccountManager shared];
	[accounts prepareForLaunch];
	[[TGChatHistoryCache shared] setAccountScope:
			[TGAccountManager scopeForSlot:accounts.currentSlot]];
	[self watchAccountSwitching];
	NSString *databaseDirectory = [TGDiskCache databaseDirectory];
	if (isBackgroundLaunch) {
		self.deferredUIBuild = YES;
	} else {
		[self buildWindowAndInitialUI];
	}

	__weak typeof(self) weakSelf = self;
	self.passcodeUnlockObserverToken = [TGPasscodeLockDidUnlock observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf openPendingNotificationChat];
	}];
	[[TGPasscodeLock shared] applicationDidFinishLaunching];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			AppDelegate *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[TGLaunchSnapshot restoreShippedImage:@"snapshot capture removed"];
			if (![RootViewController iconBadgeWasPushed]) {
				NSInteger lastKnownBadge = 0;
				for (NSDictionary *account in [TGAccountManager shared].accounts)
					lastKnownBadge += [account[@"unread"] integerValue];
				[UIApplication sharedApplication].applicationIconBadgeNumber = lastKnownBadge < 0 ? 0 : lastKnownBadge;
			}
		});

	if (!accounts.slotError)
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
				[TGDiskCache sweep];
			});

	if (accounts.slotError) {
		NSLog(@"TDLib not started: no account is opened");
	} else if (self.safeMode) {
		self.tdlibStartDeferred = YES;
		NSLog(@"TDLib start deferred: state=%d safeMode=1",
			(int)application.applicationState);
	} else {
		[self scheduleTDLibStart];
	}
	if (!accounts.slotError)
		[TGDiskCache releaseDatabaseProtectionAtPath:databaseDirectory];

	UILocalNotification *launchNotification =
		launchOptions[UIApplicationLaunchOptionsLocalNotificationKey];
	if ([launchNotification isKindOfClass:[UILocalNotification class]]) {
		self.pendingNotificationChatId =
			[[TGNotificationManager shared] chatIdForLocalNotification:launchNotification];
		self.pendingNotificationThreadId =
			[[TGNotificationManager shared] threadIdForLocalNotification:launchNotification];
	}

	self.notificationManagerOpenChatObserverToken = [TGNotificationManagerDidRequestOpenChat
		observe:^(TGNotificationManagerDidRequestOpenChatPayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf notificationManagerDidRequestOpenChat:payload];
		}];

	[self installMusicPlayerBarHooks];
	[self installCrossLayerProviders];

	if ([self respondsToSelector:@selector(installHarnessCommandWatcher)])
		[self installHarnessCommandWatcher];

	NSURL *launchURL = launchOptions[UIApplicationLaunchOptionsURLKey];
	if ([launchURL isKindOfClass:[NSURL class]]) {
		__weak typeof(self) weakDelegate = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakDelegate handleAppURL:launchURL];
		});
	}
	return YES;
}

#pragma mark - memory

- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application {
	NSLog(@"memory warning: dropping discardable caches");
	[TGIcons flush];
	[TGRemoteImageView tgPurgeMemoryCache];
	[[NSURLCache sharedURLCache] removeAllCachedResponses];
}

- (void)applicationWillResignActive:(UIApplication *)application {
	[[TGPasscodeLock shared] applicationWillResignActive];
	[TGPreferences flush];
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
	[self startTDLibAfterFirstLayout];
	[[TGPasscodeLock shared] applicationDidEnterBackground];
	[TGChatService saveCachedChats];
	[TGIcons flush];
	[[NSURLCache sharedURLCache] removeAllCachedResponses];
	[[TGNotificationManager shared] applicationDidEnterBackground];
	[[TGBackgroundSession shared] applicationDidEnterBackground:application];

	[TGDiskCache reassertDatabaseProtectionAtPath:[TGDiskCache databaseDirectory]];

	if (![application respondsToSelector:@selector(beginBackgroundTaskWithExpirationHandler:)]) {
		[[TGBackgroundSession shared] releasePrimarySocket];
		[TGSettingsService suspendForBackgroundWithCompletion:nil];
		return;
	}
	TGEnterBackgroundSuspension(application, self.safeMode);
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
	if (self.deferredUIBuild)
		[self buildWindowAndInitialUI];
	[[TGPasscodeLock shared] applicationWillEnterForeground];
	[[TGBackgroundSession shared] applicationWillEnterForeground:application];
	TGEndBackgroundTask();
	[TGSettingsService resumeFromBackground];
}

- (void)applicationWillTerminate:(UIApplication *)application {
	[TGSettingsService setSelfOnline:NO];
	TGClearUncleanLaunches();
	[TGPreferences flush];
}

- (void)remoteControlReceivedWithEvent:(UIEvent *)event {
	[[TGMusicPlayer shared] handleRemoteControlEvent:event];
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
	[[TGPasscodeLock shared] applicationDidBecomeActive];
	[[TGNotificationManager shared] applicationDidBecomeActive];
	[self openPendingNotificationChat];
	[TGPreferenceFaultNotice presentPending];

	if (self.tdlibStartDeferred) {
		self.tdlibStartDeferred = NO;
		[self startTDLib];
	}

	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			if ([UIApplication sharedApplication].applicationState == UIApplicationStateActive)
				TGClearUncleanLaunches();
		});
}

- (void)application:(UIApplication *)application
	didReceiveLocalNotification:(UILocalNotification *)notification {
	int64_t chatId = [[TGNotificationManager shared]
		chatIdForLocalNotification:notification];
	if (!chatId)
		return;
	int64_t threadId = [[TGNotificationManager shared]
		threadIdForLocalNotification:notification];
	if (application.applicationState == UIApplicationStateActive) {
		[[TGNotificationManager shared] clearNotificationsForChat:chatId];
		return;
	}
	self.pendingNotificationChatId = chatId;
	self.pendingNotificationThreadId = threadId;
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kAppLanguagePackAlertTag) {
		[self handleLanguagePackAlert:alertView buttonIndex:buttonIndex];
		return;
	}

	if (alertView.tag == kAppJoinLinkAlertTag) {
		[self handleJoinLinkAlert:alertView buttonIndex:buttonIndex];
		return;
	}

	if (alertView.tag != kAppBotStartAlertTag)
		return;
	NSString *link = self.pendingBotStartLink;
	self.pendingBotStartLink = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !link.length)
		return;
	[self startPendingAppBotLink:link];
}

@end
