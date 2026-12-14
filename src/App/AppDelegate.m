#import "AppDelegate+Private.h"
<<<<<<< HEAD
=======
#import "TGCapabilities.h"
#import "TGCustomEmojiCache.h"
#import "TGRichText.h"
#import "TGMusicPlayerViewController.h"
#import "TGMusicPlayerBar.h"
#import <objc/runtime.h>
#import <execinfo.h>
#import <signal.h>
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLazyFramework.h"
#import "TGLaunchSnapshot.h"
#import "TGPasscodeLock.h"
#import "TGPasscodeLockPresenter.h"
>>>>>>> origin/issue-60-layers
#import "RootViewController.h"
#import "TGAccountManager.h"
<<<<<<< HEAD
#import "TGAppLog.h"
#import "TGBackgroundSession.h"
#import "TGBackgroundSuspension.h"
=======
#import "TGAlertView.h"
#import "TGChatHistoryCache.h"
#import "TGClient.h"
#import "TGAppCacheCoordinator.h"
#import "TGLoginService.h"
#import "TGClient+Account.h"
#import "TGClient+UserStatus.h"
#import "TGClient+Translation.h"
#import "TGClient+Private.h"
#import "TGClient+Bots.h"
#import "TGBotService.h"
#import "TGBotStartLink.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+TDSenders.h"
#import "TGChatDerivation.h"
#import "TDLib.h"
#import "TGTheme.h"
#import "TGSnackbar.h"
#import "TGPreferenceFaultNotice.h"
#import "TGChatListHelpers.h"
>>>>>>> origin/issue-60-layers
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
	if (self.floodWaitObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.floodWaitObserverToken];
	if (self.slotRecoveredObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.slotRecoveredObserverToken];
}

- (void)buildWindowAndInitialUI {
	if (self.window.rootViewController)
		return;
	[self.appCoordinator start];
	if ([TGAccountManager shared].slotError)
		return;
	[self.window makeKeyAndVisible];
	TGMarkFirstFrame(@"FIRST FRAME");
	self.deferredUIBuild = NO;
	if (!self.appCoordinator.chatListWillLayOut)
		[self startTDLibAfterFirstLayout];
	[self.appCoordinator applyKnownAuthState];
}

- (BOOL)application:(UIApplication *)application
	didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	TGOpenTimingSetFrameCapture(^(NSString *name) {
		TGCaptureFrame(name);
	});
	TGMarkLaunchStage(@"didFinishLaunching");
	[TGDecodeFault persistInCachesDirectory];
	[TGTableKit setEnvironment:[[TGTableKitEnvironment alloc] init]];
	[TGPreferenceFaultNotice setPresenter:^BOOL(NSString *text) {
		UIView *host = TGMainWindow().rootViewController.view;
		if (!host)
			return NO;
		[TGSnackbar showInView:host text:text seconds:3 onCommit:nil];
		return YES;
	}];
	TGInstallCrashLogging();
	BOOL isBackgroundLaunch = application.applicationState == UIApplicationStateBackground;
	TGRecordLaunchSafeMode(TGShouldEnterSafeMode());
	if (TGLaunchSafeMode())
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
<<<<<<< HEAD
	self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
	TGMarkLaunchStage(@"window created");
	self.appCoordinator = [[TGAppCoordinator alloc] initWithWindow:self.window];
	[self.appCoordinator observeAppEvents];
=======
	TGInstallAppCacheCoordinator();
	[TGClient shared].isTrackingUserInteraction = ^BOOL {
		return [[[NSRunLoop mainRunLoop] currentMode] isEqualToString:UITrackingRunLoopMode];
	};
	[self watchAccountSwitching];
>>>>>>> origin/issue-60-layers
	NSString *databaseDirectory = [TGDiskCache databaseDirectory];
	if (isBackgroundLaunch) {
		self.deferredUIBuild = YES;
	} else {
		[self buildWindowAndInitialUI];
	}

	__weak typeof(self) weakSelf = self;
	self.slotRecoveredObserverToken = [TGAccountSlotRecovered observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishAccountSlotRecovery];
	}];
<<<<<<< HEAD
	[self.appCoordinator applicationDidFinishLaunching];
=======
	TGInstallPasscodeLockPresenter();
	[[TGPasscodeLock shared] applicationDidFinishLaunching];
>>>>>>> origin/issue-60-layers
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			AppDelegate *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (![RootViewController iconBadgeWasPushed]) {
				NSInteger lastKnownBadge = 0;
				for (NSDictionary *account in [TGAccountManager shared].accounts)
					lastKnownBadge += [account[@"unread"] integerValue];
				[UIApplication sharedApplication].applicationIconBadgeNumber = lastKnownBadge < 0 ? 0 : lastKnownBadge;
			}
		});

	if (!accounts.slotError)
		TGRunAfterLaunchSettles(^{
			[TGDiskCache sweep];
		});

	if (accounts.slotError) {
		NSLog(@"TDLib not started: no account is opened");
	} else if (TGLaunchSafeMode()) {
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
		[self.appCoordinator
			notePendingNotificationChatId:[[TGNotificationManager shared] chatIdForLocalNotification:launchNotification]
								 threadId:[[TGNotificationManager shared] threadIdForLocalNotification:launchNotification]];
	}

	[self installMusicPlayerBarHooks];
	[self installAccountStateResetHooks];
	[self installClientStorageHooks];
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
	[self.appCoordinator applicationWillResignActive];
	[TGPreferences flush];
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
	[self startTDLibAfterFirstLayout];
	[self.appCoordinator applicationDidEnterBackground];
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
	TGEnterBackgroundSuspension(application, TGLaunchSafeMode());
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
	if (self.deferredUIBuild)
		[self buildWindowAndInitialUI];
	[self.appCoordinator applicationWillEnterForeground];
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
	[self.appCoordinator applicationDidBecomeActive];
	[[TGNotificationManager shared] applicationDidBecomeActive];
	[self.appCoordinator openPendingNotificationChat];
	[TGPreferenceFaultNotice presentPending];

	if (self.tdlibStartDeferred) {
		self.tdlibStartDeferred = NO;
		[self startTDLib];
	}

	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kCleanLaunchStabilityWindow * NSEC_PER_SEC)),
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
	[self.appCoordinator notePendingNotificationChatId:chatId threadId:threadId];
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
