#import "TGDetailPlaceholderView.h"
#import "TGAppCoordinator.h"
#import "AppDelegate+Private.h"
#import "TGAppCoordinator+URLRouting.h"
#import "RootViewController.h"
#import "TGAccountManager.h"
#import "TGAppLog.h"
#import "TGBackgroundSession.h"
#import "TGBackgroundSuspension.h"
#import "TGChatCell.h"
#import "TGChatCellWidths.h"
#import "TGDebugScheme.h"
#import "TGChatHistoryCache.h"
#import "TGChatListHelpers.h"
#import "TGChatService.h"
#import "TGDecodeFault.h"
#import "TGDiskCache.h"
#import "TGIcons.h"
#import "TGIncomingCallRouter.h"
#import "TGLaunchSafety.h"
#import "TGLaunchScreenChoice.h"
#import "TGLaunchSnapshot.h"
#import "TGOpenTiming.h"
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
#import "TGAlertView.h"
#import "TGTableKit.h"
#import "TGTableKitEnvironment.h"
#import "TGTopController.h"
#import "TGLoginCoordinator.h"
#import "TGStrings.h"
#import "TGImageRender.h"
#import "TGClient.h"
#import "TGAccountStorage.h"
#import "TGBackgroundSession.h"
#import "TGStarsViewController.h"
#import "TGSettingsDefaults.h"
#import "TGStickerPanelView.h"
#import "TGStickerThumbnailCache.h"
#import "TGGifPickerViewController.h"
#import "TGAudioMetadata.h"
#import "TGStoryService.h"
#import "TGStoryComposer.h"

static void TGCaptureFrame(NSString *name) {
	if (![TGPreferences captureFrames])
		return;
	UIWindow *window = [[UIApplication sharedApplication] keyWindow];
	if (!window)
		return;
	CGFloat scale = [UIScreen mainScreen].scale;
	UIImage *shot = TGRenderImage(window.bounds.size, YES, scale, ^{
		[window.layer renderInContext:UIGraphicsGetCurrentContext()];
	});
	NSString *cache = [NSSearchPathForDirectoriesInDomains(
		NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
	[UIImagePNGRepresentation(shot)
		writeToFile:[cache stringByAppendingPathComponent:name]
		 atomically:YES];
	NSLog(@"PERF captured %@", name);
}

static const NSTimeInterval kCleanLaunchStabilityWindow = 30.0;

@interface AppDelegate ()
@property (nonatomic, strong) TGLoginCoordinator *loginCoordinator;
@property (nonatomic, strong) NSOperationQueue *syncData;
@property (nonatomic, strong) NSString *smallPhotoCache;
@property (nonatomic, strong) NSString *peerPhotoCache;
@property (nonatomic, strong) NSString *imagesCache;
@property (nonatomic, strong) NSString *filesCache;
@property (nonatomic, strong) NSString *thumbDocCache;
@property (nonatomic, assign) BOOL showNotifications;
@property (nonatomic, assign) BOOL deferredUIBuild;
@property (nonatomic, strong) id accountStateResetObserverToken;
@property (nonatomic, strong) NSMutableArray *clientStorageObserverTokens;
@end

@implementation AppDelegate

- (void)runAfterLaunchSettles:(void (^)(void))work {
	if (!self.appCoordinator.chatListWillLayOut) {
		work();
		return;
	}
	__block id token = nil;
	token = [TGChatListFirstLayoutCommitted observe:^{
		[[NSNotificationCenter defaultCenter] removeObserver:token];
		work();
	}];
}

- (void)buildWindowAndInitialUI {
	if (self.window.rootViewController)
		return;
	[self.appCoordinator start];
	if ([TGAccountManager shared].slotError)
		return;
	[self.window makeKeyAndVisible];
	TGMarkFirstFrame(@"FIRST FRAME");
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
		[TGAlertView presentErrorWithTitle:TGStr_Error_SettingReset() message:text];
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

	for (NSString *name in @[ @"s", @"peer", @"images", @"files", @"docThumbs" ]) {
		NSString *path = [cache stringByAppendingPathComponent:name];
		[NSFileManager.defaultManager createDirectoryAtPath:path
								withIntermediateDirectories:YES
												 attributes:nil
													  error:NULL];
	}

	[[NSFileManager defaultManager] changeCurrentDirectoryPath:
			[[NSBundle mainBundle] bundlePath]];
	TGAccountManager *accounts = [TGAccountManager shared];
	[accounts prepareForLaunch];
	[[TGChatHistoryCache shared] setAccountScope:
			[TGAccountManager scopeForSlot:accounts.currentSlot]];
	self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
	TGMarkLaunchStage(@"window created");
	self.appCoordinator = [[TGAppCoordinator alloc] initWithWindow:self.window];
	[self.appCoordinator observeAppEvents];
	self.tdlibStarter = [[TGTDLibStarter alloc] init];
	NSString *databaseDirectory = [TGDiskCache databaseDirectory];
	if (!isBackgroundLaunch)
		[self buildWindowAndInitialUI];

	[self.appCoordinator applicationDidFinishLaunching];
	[self runAfterLaunchSettles:^{
		if (![RootViewController iconBadgeWasPushed]) {
			NSInteger lastKnownBadge = 0;
			for (NSDictionary *account in [TGAccountManager shared].accounts)
				lastKnownBadge += [account[@"unread"] integerValue];
			[UIApplication sharedApplication].applicationIconBadgeNumber = lastKnownBadge < 0 ? 0 : lastKnownBadge;
		}
	}];

	if (!accounts.slotError)
		[self runAfterLaunchSettles:^{
			[TGDiskCache sweep];
		}];

	if (accounts.slotError) {
		NSLog(@"TDLib not started: no account is opened");
	} else if (TGLaunchSafeMode()) {
		[self.tdlibStarter deferStart];
		NSLog(@"TDLib start deferred: state=%d safeMode=1",
			(int)application.applicationState);
	} else {
		[self.tdlibStarter scheduleStartWaitingForFirstLayout:self.appCoordinator.chatListWillLayOut];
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

	[self installAccountStateResetHooks];
	[self installClientStorageHooks];

#if TG_INTERNAL_BUILD
	self.debugHarness = [[TGDebugHarness alloc] initWithCoordinator:self.appCoordinator];
	[self.debugHarness installHarnessCommandWatcher];
#endif

	NSURL *launchURL = launchOptions[UIApplicationLaunchOptionsURLKey];
	if ([launchURL isKindOfClass:[NSURL class]]) {
		__weak typeof(self) weakDelegate = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakDelegate handleURL:launchURL];
		});
	}
	return YES;
}

- (BOOL)application:(UIApplication *)application
			openURL:(NSURL *)url
  sourceApplication:(NSString *)sourceApplication
		 annotation:(id)annotation {
	return [self handleURL:url];
}

- (void)installClientStorageHooks {
	[TGClient shared].accountStorage = [TGAccountStorage shared];
	self.clientStorageObserverTokens = [NSMutableArray array];
	[self.clientStorageObserverTokens addObject:[TGClientTDLibHandleOpened observe:^(TGClientTDLibHandleOpenedPayload *payload) {
		[[TGBackgroundSession shared] attachToTDLibHandle:(void *)(intptr_t)payload.handle];
	}]];
	[self.clientStorageObserverTokens addObject:[TGClientDataReceived observe:^{
		[[TGBackgroundSession shared] noteDataReceived];
	}]];
	[self.clientStorageObserverTokens addObject:[TGClientConnectionReady observe:^{
		[[TGBackgroundSession shared] noteConnectionReady];
	}]];
	[self.clientStorageObserverTokens addObject:[TGClientDidLogOut observe:^{
		[TGRemoteImageView tgPurgeMemoryCache];
	}]];
}

- (void)installAccountStateResetHooks {
	self.accountStateResetObserverToken = [TGClientAccountStateDidReset observe:^{
		[TGStoryService cancelStoryPostsForAccountSwitch];
		[TGStoryComposer cancelAllForAccountSwitch];
		[TGRemoteImageView tgPurgeMemoryCache];
		[TGStarsViewController resetPaidMediaUnlocksForAccountSwitch];
		TGSettingsResetAutoDownloadPresetCacheForAccountSwitch();
		TGSettingsResetDataSaverCacheForAccountSwitch();
		[TGStickerPanelView resetSectionSnapshotForAccountSwitch];
		[TGStickerThumbnailCache purgeMemory];
		[TGGifPickerViewController purgeVideoStillCacheForAccountSwitch];
		[TGMusicPlayer resetForAccountSwitch];
		[TGAudioMetadata flush];
	}];
}

- (BOOL)handleURL:(NSURL *)url {
#if TG_INTERNAL_BUILD
	if ([url.scheme isEqualToString:TGDebugURLScheme()])
		return [self.debugHarness handleDebugHarnessURL:url];
#endif
	return [self.appCoordinator handleAppURL:url];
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
	[self.tdlibStarter startIfPending];
	[self.appCoordinator applicationDidEnterBackground];
	[TGChatService saveCachedChats];
	[TGIcons flush];
	[[NSURLCache sharedURLCache] removeAllCachedResponses];
	[[TGNotificationManager shared] applicationDidEnterBackground];
	[[TGBackgroundSession shared] applicationDidEnterBackground:application];

	[TGDiskCache reassertDatabaseProtectionAtPath:[TGDiskCache databaseDirectory]];

	TGEnterBackgroundSuspension(application, TGLaunchSafeMode());
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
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

	[self.tdlibStarter startIfDeferred];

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

@end
