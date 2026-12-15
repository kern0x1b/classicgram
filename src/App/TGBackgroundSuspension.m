#import "TGBackgroundSuspension.h"
#import "TGBackgroundSession.h"
#import "TGCall.h"
#import "TGLiveLocationService.h"
#import "TGNotificationCatalog.h"
#import "TGSettingsService.h"

static UIBackgroundTaskIdentifier TGBackgroundTask;
static BOOL TGBackgroundTaskActive = NO;
static NSMutableArray *TGBackgroundWorkObservers = nil;

static void TGStopWatchingBackgroundWork(void) {
	for (id token in TGBackgroundWorkObservers)
		[[NSNotificationCenter defaultCenter] removeObserver:token];
	TGBackgroundWorkObservers = nil;
}

void TGEndBackgroundTask(void) {
	if (!TGBackgroundTaskActive)
		return;
	TGBackgroundTaskActive = NO;
	TGStopWatchingBackgroundWork();
	[[UIApplication sharedApplication] endBackgroundTask:TGBackgroundTask];
}

static const NSTimeInterval kBackgroundSuspendMargin = 20.0;
static const NSTimeInterval kBackgroundSuspendMaxLead = 4.0 * 60.0 * 60.0;

static void TGSuspendTDLibForBackground(void) {
	TGStopWatchingBackgroundWork();
	[[TGBackgroundSession shared] releasePrimarySocket];
	[TGSettingsService suspendForBackgroundWithCompletion:^{
		TGEndBackgroundTask();
	}];
}

static BOOL TGHasActiveCall(void) {
	TGCallState state = [TGCall shared].state;
	return state != TGCallStateNone && state != TGCallStateEnded && state != TGCallStateFailed;
}

static BOOL TGHasBackgroundWork(void) {
	return [[TGLiveLocationService shared] hasActiveShares] || TGHasActiveCall();
}

static void TGSuspendWhenBackgroundWorkEnds(void) {
	if (TGBackgroundWorkObservers)
		return;
	TGBackgroundWorkObservers = [[NSMutableArray alloc] init];
	void (^workMaybeEnded)(void) = ^{
		if (!TGBackgroundTaskActive) {
			TGStopWatchingBackgroundWork();
			return;
		}
		if (TGHasBackgroundWork())
			return;
		TGSuspendTDLibForBackground();
	};
	[TGBackgroundWorkObservers addObject:[TGCallStateDidChange observeObject:nil
																	   queue:[NSOperationQueue mainQueue]
																	   block:^{
																		   workMaybeEnded();
																	   }]];
	[TGBackgroundWorkObservers addObject:[TGLiveLocationActiveDidChange observeOnMainQueue:^(TGLiveLocationActiveDidChangePayload *payload) {
		workMaybeEnded();
	}]];
}

static void TGScheduleBackgroundSuspend(UIApplication *application) {
	NSTimeInterval lead = application.backgroundTimeRemaining - kBackgroundSuspendMargin;
	if (lead < 1.0)
		lead = 1.0;
	if (lead > kBackgroundSuspendMaxLead)
		lead = kBackgroundSuspendMaxLead;
	if (TGHasBackgroundWork())
		TGSuspendWhenBackgroundWorkEnds();
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(lead * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			if (!TGBackgroundTaskActive)
				return;
			if (TGHasBackgroundWork()) {
				TGSuspendWhenBackgroundWorkEnds();
				return;
			}
			TGSuspendTDLibForBackground();
		});
}

void TGEnterBackgroundSuspension(UIApplication *application, BOOL safeMode) {
	if (TGBackgroundTaskActive)
		return;

	TGBackgroundTaskActive = YES;
	TGBackgroundTask = [application beginBackgroundTaskWithExpirationHandler:^{
		TGSuspendTDLibForBackground();
	}];

	if (safeMode) {
		TGSuspendTDLibForBackground();
		return;
	}

	TGScheduleBackgroundSuspend(application);
}
