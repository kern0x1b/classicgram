<<<<<<< HEAD
=======
#import "TGClient+ChatStore.h"
#import "TGDecodeFault.h"
#import "TGMainThreadWatchdog.h"
#import "TGTableKit.h"
#import "TGTableKitEnvironment.h"
#import "TGNotificationCatalog.h"
#import "TGPreferences.h"
#import "TGPerfLogging.h"
#import "TDError.h"
#import "TGFloodWaitText.h"
#import "AppDelegate.h"
#import "TGBotAddToChat.h"
#import "TGFriendlyError.h"
#import "TGInAppBannerView.h"
#import "TGVisibleAlerts.h"
>>>>>>> origin/issue-60-banner-offset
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
#import "TGPreferenceFaultNotice.h"
#import "TGPreferences.h"
#import "TGReachabilityMonitor.h"
#import "TGRemoteImageView.h"
#import "TGSettingsService.h"
<<<<<<< HEAD
#import "TGSnackbar.h"
#import "TGTableKit.h"
#import "TGTableKitEnvironment.h"
=======
#include <stdio.h>
#include <sys/sysctl.h>
#include <mach/mach.h>
#include <dlfcn.h>
#include <malloc/malloc.h>
#include <fcntl.h>
#include <sys/ucontext.h>
#include <unistd.h>

extern void TGEmojiPurgeImages(void);

static const NSInteger kAppBotStartAlertTag = 123;

static NSTimeInterval TGLaunchStarted = 0;
static NSTimeInterval TGOpenStarted = 0;
static BOOL TGOpenFrameSeen = NO;
static BOOL TGOpenSettledSeen = NO;
static unsigned long long TGResidentPeak = 0;
static volatile double TGMainPingAt = 0;

unsigned long long TGResidentBytes(void) {
	struct task_basic_info info;
	mach_msg_type_number_t count = TASK_BASIC_INFO_COUNT;
	if (task_info(mach_task_self(), TASK_BASIC_INFO, (task_info_t)&info, &count) != KERN_SUCCESS)
		return 0;
	unsigned long long rss = (unsigned long long)info.resident_size;
	if (rss > TGResidentPeak)
		TGResidentPeak = rss;
	return rss;
}

static double TGProcessCPUSeconds(void) {
	double total = 0;
	struct task_basic_info basic;
	mach_msg_type_number_t count = TASK_BASIC_INFO_COUNT;
	if (task_info(mach_task_self(), TASK_BASIC_INFO, (task_info_t)&basic, &count) == KERN_SUCCESS) {
		total += basic.user_time.seconds + basic.user_time.microseconds / 1e6;
		total += basic.system_time.seconds + basic.system_time.microseconds / 1e6;
	}
	struct task_thread_times_info times;
	count = TASK_THREAD_TIMES_INFO_COUNT;
	if (task_info(mach_task_self(), TASK_THREAD_TIMES_INFO, (task_info_t)&times, &count) == KERN_SUCCESS) {
		total += times.user_time.seconds + times.user_time.microseconds / 1e6;
		total += times.system_time.seconds + times.system_time.microseconds / 1e6;
	}
	return total;
}

static unsigned int TGThreadCount(void) {
	thread_act_array_t threads;
	mach_msg_type_number_t count = 0;
	if (task_threads(mach_task_self(), &threads, &count) != KERN_SUCCESS)
		return 0;
	for (mach_msg_type_number_t i = 0; i < count; i++)
		mach_port_deallocate(mach_task_self(), threads[i]);
	vm_deallocate(mach_task_self(), (vm_address_t)threads, count * sizeof(thread_t));
	return (unsigned int)count;
}

void TGMemZoneReport(NSString *tag) {
	vm_address_t *zones = NULL;
	unsigned int count = 0;
	if (malloc_get_all_zones(mach_task_self(), NULL, &zones, &count) != KERN_SUCCESS)
		return;
	unsigned long long inUse = 0;
	for (NSInteger i = 0; i < count; i++) {
		malloc_zone_t *zone = (malloc_zone_t *)zones[i];
		if (!zone || !zone->introspect)
			continue;
		malloc_statistics_t stats;
		memset(&stats, 0, sizeof(stats));
		malloc_zone_statistics(zone, &stats);
		inUse += stats.size_in_use;
		if (stats.size_in_use > 262144)
			NSLog(@"PERF zone %@ %s in_use=%.2f MB allocated=%.2f MB blocks=%u",
				tag, malloc_get_zone_name(zone) ?: "unnamed",
				stats.size_in_use / 1048576.0, stats.size_allocated / 1048576.0,
				stats.blocks_in_use);
	}
	NSLog(@"PERF zone %@ TOTAL malloc in_use=%.2f MB", tag, inUse / 1048576.0);
}

static thread_t TGMainThreadPort = MACH_PORT_NULL;
volatile BOOL TGStackSamplingOn = NO;

#if defined(__arm__)
static BOOL TGPeek(const void *address, void *into, size_t length) {
	vm_size_t got = 0;
	if (vm_read_overwrite(mach_task_self(), (vm_address_t)address, length,
			(vm_address_t)into, &got) != KERN_SUCCESS)
		return NO;
	return got == length;
}
#endif

static int TGCaptureMainStack(void **frames, int maximum) {
	if (TGMainThreadPort == MACH_PORT_NULL)
		return 0;
	if (thread_suspend(TGMainThreadPort) != KERN_SUCCESS)
		return 0;
	NSInteger found = 0;
#if defined(__arm__)
	_STRUCT_ARM_THREAD_STATE state;
	mach_msg_type_number_t count = ARM_THREAD_STATE_COUNT;
	if (thread_get_state(TGMainThreadPort, ARM_THREAD_STATE,
			(thread_state_t)&state, &count) == KERN_SUCCESS) {
		frames[found++] = (void *)state.__pc;
		if (state.__lr && found < maximum)
			frames[found++] = (void *)state.__lr;
		const void **link = (const void **)state.__r[7];
		while (found < maximum && link && ((uintptr_t)link & 3) == 0) {
			const void *next = NULL;
			const void *returnAddress = NULL;
			if (!TGPeek(link, &next, sizeof(next)))
				break;
			if (!TGPeek(link + 1, &returnAddress, sizeof(returnAddress)))
				break;
			if (!returnAddress)
				break;
			frames[found++] = (void *)returnAddress;
			if ((const void **)next <= link)
				break;
			link = (const void **)next;
		}
	}
#endif
	thread_resume(TGMainThreadPort);
	return found;
}

static void TGLogMainStack(void) {
	void *frames[48];
	NSInteger found = TGCaptureMainStack(frames, 48);
	if (found <= 0)
		return;
	char line[8192];
	size_t used = 0;
	for (NSInteger i = 0; i < found; i++) {
		Dl_info info;
		memset(&info, 0, sizeof(info));
		const char *symbol = "?";
		const char *image = "?";
		if (dladdr(frames[i], &info)) {
			if (info.dli_sname)
				symbol = info.dli_sname;
			if (info.dli_fname) {
				const char *slash = strrchr(info.dli_fname, '/');
				image = slash ? slash + 1 : info.dli_fname;
			}
		}
		size_t room = sizeof(line) - used;
#if defined(TG_INTERNAL_BUILD)
		int written = snprintf(line + used, room, "%s%s`%s#0x%08lx@0x%08lx",
			i ? " < " : "", image, symbol,
			(unsigned long)(uintptr_t)frames[i],
			(unsigned long)(uintptr_t)info.dli_fbase);
#else
		int written = snprintf(line + used, room, "%s%s`%s", i ? " < " : "", image, symbol);
#endif
		if (written < 0 || (size_t)written >= room)
			break;
		used += (size_t)written;
	}
	line[sizeof(line) - 1] = 0;
	NSLog(@"PERF stack | %s", line);
}

void TGRegionReport(NSString *tag) {
	vm_address_t address = 0;
	unsigned long long byTag[256];
	unsigned long long dirtyByTag[256];
	memset(byTag, 0, sizeof(byTag));
	memset(dirtyByTag, 0, sizeof(dirtyByTag));

	while (1) {
		vm_size_t size = 0;
		uint32_t depth = 1;
		struct vm_region_submap_info_64 info;
		mach_msg_type_number_t count = VM_REGION_SUBMAP_INFO_COUNT_64;
		if (vm_region_recurse_64(mach_task_self(), &address, &size, &depth,
				(vm_region_recurse_info_t)&info, &count) != KERN_SUCCESS)
			break;
		if (info.is_submap) {
			depth++;
			continue;
		}
		NSInteger slot = info.user_tag & 0xFF;
		byTag[slot] += (unsigned long long)info.pages_resident * vm_page_size;
		dirtyByTag[slot] += (unsigned long long)info.pages_dirtied * vm_page_size;
		address += size;
	}

	for (NSInteger i = 0; i < 256; i++) {
		if (byTag[i] < 1048576)
			continue;
		NSLog(@"PERF region %@ tag=%ld resident=%.2f MB dirty=%.2f MB",
			tag, (long)i, byTag[i] / 1048576.0, dirtyByTag[i] / 1048576.0);
	}
}

void TGMemMark(NSString *tag) {
	vm_address_t *zones = NULL;
	unsigned int count = 0;
	unsigned long long inUse = 0;
	if (malloc_get_all_zones(mach_task_self(), NULL, &zones, &count) == KERN_SUCCESS) {
		for (NSInteger i = 0; i < count; i++) {
			malloc_zone_t *zone = (malloc_zone_t *)zones[i];
			if (!zone || !zone->introspect)
				continue;
			malloc_statistics_t stats;
			memset(&stats, 0, sizeof(stats));
			malloc_zone_statistics(zone, &stats);
			inUse += stats.size_in_use;
		}
	}
	NSLog(@"PERF mem %@ rss=%.2f MB peak=%.2f MB heap=%.2f MB cpu=%.2f s threads=%u",
		tag, TGResidentBytes() / 1048576.0, TGResidentPeak / 1048576.0,
		inUse / 1048576.0, TGProcessCPUSeconds(), TGThreadCount());
}

static NSTimeInterval TGProcessStarted(void) {
	static NSTimeInterval started = -1;
	if (started >= 0)
		return started;
	int name[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
	struct kinfo_proc info;
	size_t length = sizeof(info);
	memset(&info, 0, sizeof(info));
	if (sysctl(name, 4, &info, &length, NULL, 0) != 0 || length == 0) {
		started = 0;
		return started;
	}
	NSTimeInterval unix = info.kp_proc.p_starttime.tv_sec +
		info.kp_proc.p_starttime.tv_usec / 1e6;
	started = unix - NSTimeIntervalSince1970;
	return started;
}

static double TGSinceTap(void) {
	NSTimeInterval started = TGProcessStarted();
	if (started <= 0)
		return -1;
	return ([NSDate timeIntervalSinceReferenceDate] - started) * 1000.0;
}

void TGRedirectLogToFile(void) {
	NSString *cache = [NSSearchPathForDirectoriesInDomains(
		NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
	NSString *log = [cache stringByAppendingPathComponent:@"log.txt"];
	NSString *lastlog = [cache stringByAppendingPathComponent:@"lastlog.txt"];
	[[NSFileManager defaultManager] removeItemAtPath:lastlog error:nil];
	[[NSFileManager defaultManager] moveItemAtPath:log toPath:lastlog error:nil];
	freopen(log.UTF8String, "a+", stderr);
	setvbuf(stderr, NULL, _IOLBF, 0);
}

void TGNoteImageReady(NSTimeInterval when) {
	if (when <= 0)
		return;
	NSTimeInterval started = TGProcessStarted();
	if (started <= 0)
		return;
	NSLog(@"PERF launch (tap +%.0f ms): image ready, dyld and the kernel done",
		(when - started) * 1000.0);
}

void TGMarkLaunchStage(NSString *stage) {
	if (TGLaunchStarted <= 0)
		TGLaunchStarted = [NSDate timeIntervalSinceReferenceDate];
	NSLog(@"PERF launch +%.0f ms (tap +%.0f ms): %@ rss=%.2f MB cpu=%.2f s",
		([NSDate timeIntervalSinceReferenceDate] - TGLaunchStarted) * 1000.0,
		TGSinceTap(), stage,
		TGResidentBytes() / 1048576.0, TGProcessCPUSeconds());
}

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

void TGMarkFirstFrame(NSString *stage) {
	[CATransaction begin];
	[CATransaction setCompletionBlock:^{
		TGMarkLaunchStage(stage);
		TGCaptureFrame(@"firstframe.png");
	}];
	[CATransaction commit];
}

void TGBeginOpenTimingFromTap(void) {
	TGOpenStarted = [NSDate timeIntervalSinceReferenceDate];
	TGOpenFrameSeen = NO;
	TGOpenSettledSeen = NO;
}

void TGBeginOpenTiming(void) {
	if (TGOpenStarted > 0)
		return;
	TGOpenStarted = [NSDate timeIntervalSinceReferenceDate];
	TGOpenFrameSeen = NO;
	TGOpenSettledSeen = NO;
}

void TGMarkOpenStage(NSString *stage) {
	if (TGOpenStarted <= 0)
		return;
	NSTimeInterval elapsed = [NSDate timeIntervalSinceReferenceDate] - TGOpenStarted;
	if (elapsed > 20.0) {
		TGOpenStarted = 0;
		return;
	}
	NSLog(@"PERF open +%.0f ms: %@", elapsed * 1000.0, stage);
}

@interface TGIncomingCallRouter : NSObject
@end

@implementation TGIncomingCallRouter

- (void)callStateChanged {
	if ([TGCall shared].state != TGCallStatePending || [TGCall shared].outgoing)
		return;
	int64_t userId = [TGCall shared].peerUserId;
	[TGCallViewController presentForUserId:userId
									  name:[TGContactsService nameForUserId:userId]
								  outgoing:NO
									 video:NO];
}

@end

void TGMarkOpenFrame(NSString *stage) {
	if (TGOpenStarted <= 0 || TGOpenFrameSeen)
		return;
	TGOpenFrameSeen = YES;
	[CATransaction begin];
	[CATransaction setCompletionBlock:^{
		TGMarkOpenStage(stage);
		TGCaptureFrame(@"openframe.png");
	}];
	[CATransaction commit];
}

void TGMarkOpenSettledFrame(NSString *stage) {
	if (TGOpenStarted <= 0 || TGOpenSettledSeen)
		return;
	TGOpenSettledSeen = YES;
	[CATransaction begin];
	[CATransaction setCompletionBlock:^{
		TGMarkOpenStage(stage);
		TGOpenStarted = 0;
		TGCaptureFrame(@"settledframe.png");
	}];
	[CATransaction commit];
}

@interface AppDelegate ()
- (void)showDatabaseKeyFailureWithMessage:(NSString *)message;
- (void)databaseKeyRetryTapped;
- (void)databaseKeyBackTapped;
@property (nonatomic, strong) id passcodeUnlockObserverToken;
@property (nonatomic, strong) id notificationBannerObserverToken;
@property (nonatomic, strong) id accountWillSwitchObserverToken;
@property (nonatomic, strong) id accountDidSwitchObserverToken;
@property (nonatomic, strong) id authStateObserverToken;
@property (nonatomic, strong) id clientErrorObserverToken;
@property (nonatomic, strong) id floodWaitObserverToken;
@end
>>>>>>> origin/issue-60-banner-offset

@implementation AppDelegate

- (void)dealloc {
	if (self.floodWaitObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.floodWaitObserverToken];
<<<<<<< HEAD
	if (self.slotRecoveredObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.slotRecoveredObserverToken];
=======
	if (self.passcodeUnlockObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.passcodeUnlockObserverToken];
	if (self.notificationBannerObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.notificationBannerObserverToken];
	if (self.accountWillSwitchObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.accountWillSwitchObserverToken];
	if (self.accountDidSwitchObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.accountDidSwitchObserverToken];
}

+ (void)tgPingMainThread {
	TGMainPingAt = [NSDate timeIntervalSinceReferenceDate];
}

+ (void)tgStackSamplerLoop {
	while (1) {
		if (TGStackSamplingOn) {
			@autoreleasepool {
				TGLogMainStack();
			}
		}
		usleep(25000);
	}
}

+ (void)tgMemorySamplerLoop {
	NSTimeInterval started = [NSDate timeIntervalSinceReferenceDate];
	double worstStall = 0;
	while (1) {
		@autoreleasepool {
			if (!TGPerfLogging()) {
				usleep(250000);
				continue;
			}
			NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
			double stall = TGMainPingAt > 0 ? (now - TGMainPingAt) : 0;
			if (stall > worstStall)
				worstStall = stall;
			NSLog(@"PERF sample +%.0f ms rss=%.2f MB peak=%.2f MB cpu=%.2f s stall=%.0f worst=%.0f threads=%u",
				(now - started) * 1000.0,
				TGResidentBytes() / 1048576.0,
				TGResidentPeak / 1048576.0,
				TGProcessCPUSeconds(),
				stall * 1000.0, worstStall * 1000.0, TGThreadCount());
		}
		usleep(250000);
	}
}

void TGStartMemorySampler(void) {
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		TGMainThreadPort = mach_thread_self();
		TGMainPingAt = [NSDate timeIntervalSinceReferenceDate];
		dispatch_async(dispatch_get_main_queue(), ^{
			[NSTimer scheduledTimerWithTimeInterval:0.05
											 target:[AppDelegate class]
										   selector:@selector(tgPingMainThread)
										   userInfo:nil
											repeats:YES];
		});
		[NSThread detachNewThreadSelector:@selector(tgMemorySamplerLoop)
								 toTarget:[AppDelegate class]
							   withObject:nil];
		[NSThread detachNewThreadSelector:@selector(tgStackSamplerLoop)
								 toTarget:[AppDelegate class]
							   withObject:nil];
	});
}

static void TGStartMemorySamplerIfRequested(void) {
	if ([TGPreferences stacksAtLaunch]) {
		TGStackSamplingOn = YES;
		TGSetPerfLogging(YES);
		TGStartMemorySampler();
	}
}

static UIBackgroundTaskIdentifier TGBackgroundTask;
static BOOL TGBackgroundTaskActive = NO;
static BOOL TGTDLibStartDeferred = NO;
static BOOL TGTDLibStartPending = NO;
static BOOL TGChatListWillLayOut = YES;
static BOOL TGSafeMode = NO;
static int64_t TGPendingNotificationChatId = 0;
static int64_t TGPendingNotificationThreadId = 0;

static void TGEndBackgroundTask(void) {
	if (!TGBackgroundTaskActive)
		return;
	TGBackgroundTaskActive = NO;
	[[UIApplication sharedApplication] endBackgroundTask:TGBackgroundTask];
}

static const NSTimeInterval kBackgroundSuspendMargin = 20.0;
static const NSTimeInterval kLiveLocationSuspendRetryInterval = 20.0;
static const NSTimeInterval kBackgroundSuspendMaxLead = 4.0 * 60.0 * 60.0;

static void TGSuspendTDLibForBackground(void) {
	[[TGBackgroundSession shared] releasePrimarySocket];
	[TGSettingsService suspendForBackgroundWithCompletion:^{
		TGEndBackgroundTask();
	}];
}

static BOOL TGHasActiveCall(void) {
	TGCallState state = [TGCall shared].state;
	return state != TGCallStateNone && state != TGCallStateEnded && state != TGCallStateFailed;
}

static void TGScheduleBackgroundSuspend(UIApplication *application) {
	NSTimeInterval lead = application.backgroundTimeRemaining - kBackgroundSuspendMargin;
	if (lead < 1.0)
		lead = 1.0;
	if (([TGClient shared].hasActiveLiveLocationShare || TGHasActiveCall()) && lead > kLiveLocationSuspendRetryInterval)
		lead = kLiveLocationSuspendRetryInterval;
	if (lead > kBackgroundSuspendMaxLead)
		lead = kBackgroundSuspendMaxLead;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(lead * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			if (!TGBackgroundTaskActive)
				return;
			if ([TGClient shared].hasActiveLiveLocationShare || TGHasActiveCall()) {
				TGScheduleBackgroundSuspend(application);
				return;
			}
			TGSuspendTDLibForBackground();
		});
}

static NSString *const TGUncleanLaunchesKey = @"tgUncleanLaunches";
static const NSUInteger kUncleanLaunchLimit = 4;
static const NSTimeInterval kUncleanLaunchWindow = 60.0;

static void TGClearUncleanLaunches(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	if (![defaults objectForKey:TGUncleanLaunchesKey])
		return;
	[defaults removeObjectForKey:TGUncleanLaunchesKey];
	[defaults synchronize];
}

static void TGNoteUncleanLaunch(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSArray *stored = [defaults arrayForKey:TGUncleanLaunchesKey];
	NSMutableArray *times = stored ? [stored mutableCopy] : [NSMutableArray array];
	[times addObject:@([NSDate timeIntervalSinceReferenceDate])];
	while (times.count > kUncleanLaunchLimit * 2)
		[times removeObjectAtIndex:0];
	[defaults setObject:times forKey:TGUncleanLaunchesKey];
	[defaults synchronize];
}

static BOOL TGShouldEnterSafeMode(void) {
	NSArray *times = [[NSUserDefaults standardUserDefaults] arrayForKey:TGUncleanLaunchesKey];
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	NSInteger recent = 0;
	for (NSNumber *stamp in times) {
		if (now - [stamp doubleValue] <= kUncleanLaunchWindow)
			recent++;
	}
	return recent >= kUncleanLaunchLimit;
}

static void TGWatchForIncomingCalls(void) {
	static TGIncomingCallRouter *router = nil;
	if (router)
		return;
	router = [[TGIncomingCallRouter alloc] init];
	[TGCallStateDidChange observeObject:nil queue:nil block:^{
		[router callStateChanged];
	}];
	[TGSystemCall install];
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
	self.window = nil;
	[self buildWindowAndInitialUI];
	if (TGSafeMode)
		TGTDLibStartDeferred = YES;
	else
		[self scheduleTDLibStart];
}

- (void)scheduleTDLibStart {
	TGTDLibStartPending = YES;
	if (!TGChatListWillLayOut) {
		[self startTDLibAfterFirstLayout];
		return;
	}
	[TGChatListFirstLayoutCommitted observe:^{
		[self startTDLibAfterFirstLayout];
	}];
>>>>>>> origin/issue-60-banner-offset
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
		UIView *host = [UIApplication sharedApplication].keyWindow.rootViewController.view;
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
	self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
	TGMarkLaunchStage(@"window created");
	self.appCoordinator = [[TGAppCoordinator alloc] initWithWindow:self.window];
	[self.appCoordinator observeAppEvents];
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
	[self.appCoordinator applicationDidFinishLaunching];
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
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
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

<<<<<<< HEAD
=======
	self.notificationBannerObserverToken = [TGNotificationManagerDidRequestBanner
		observe:^(TGNotificationManagerDidRequestBannerPayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf notificationManagerDidRequestBanner:payload];
		}];

>>>>>>> origin/issue-60-banner-offset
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

<<<<<<< HEAD
=======
- (void)installCrossLayerProviders {
	TGRichTextSetCustomEmojiImageProvider(^UIImage *(long long customEmojiId) {
		return TGCustomEmojiCachedImage(customEmojiId);
	});
	TGRichTextSetCustomEmojiImageRequester(^(long long customEmojiId) {
		TGCustomEmojiRequestImage(customEmojiId);
	});
	[TGCapabilities setVideoEncoderProbe:^BOOL {
		return [TGCall canSendVideo];
	}];
}

- (void)installMusicPlayerBarHooks {
	[TGMusicPlayerBar setHostProvider:^UIView * {
		UINavigationController *detail = [RootViewController detailNavigationController];
		if (detail && detail.isViewLoaded && detail.view.window)
			return detail.view;
		return nil;
	}];

	[TGMusicPlayerBar setFullPlayerPresenter:^{
		UIViewController *host = [UIApplication sharedApplication].keyWindow.rootViewController;
		while (host.presentedViewController)
			host = host.presentedViewController;
		if (!host)
			return;

		TGMusicPlayerViewController *screen = [[TGMusicPlayerViewController alloc] init];
		UINavigationController *navigation =
			[[UINavigationController alloc] initWithRootViewController:screen];
		[[TGTheme shared] styleNavigationBar:navigation.navigationBar];
		navigation.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
		[host presentViewController:navigation animated:YES completion:nil];
	}];
}

- (void)notificationManagerDidRequestBanner:(TGNotificationManagerDidRequestBannerPayload *)payload {
	UIView *host = self.window.rootViewController.view;
	if (!host)
		return;
	int64_t chatId = payload.chatId;
	__weak AppDelegate *weakSelf = self;
	[TGInAppBannerView showInView:host title:payload.title body:payload.body onTap:^{
		if (chatId)
			[weakSelf openChatFromNotification:chatId];
	}];
}

>>>>>>> origin/issue-60-banner-offset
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
