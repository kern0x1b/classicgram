#import "TGBackgroundSuspension.h"
#import "TGBackgroundSession.h"
#import "TGCall.h"
#import "TGClient.h"
#import "TGSettingsService.h"

static UIBackgroundTaskIdentifier TGBackgroundTask;
static BOOL TGBackgroundTaskActive = NO;

void TGEndBackgroundTask(void) {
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

void TGEnterBackgroundSuspension(UIApplication *application, BOOL safeMode) {
	if (TGBackgroundTaskActive)
		return;

	TGBackgroundTaskActive = YES;
	TGBackgroundTask = [application beginBackgroundTaskWithExpirationHandler:^{
		TGSuspendTDLibForBackground();
	}];

	if (safeMode) {
		TGSuspendTDLibForBackground();
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(25.0 * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
				TGEndBackgroundTask();
			});
		return;
	}

	TGScheduleBackgroundSuspend(application);
}
