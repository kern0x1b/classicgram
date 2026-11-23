#import "TGMainThreadWatchdog.h"
#include <unistd.h>

const NSTimeInterval TGMainThreadWatchdogThreshold = 0.25;

BOOL TGMainThreadWatchdogShouldReport(NSTimeInterval now, NSTimeInterval lastPing, NSTimeInterval threshold) {
	if (lastPing <= 0)
		return NO;
	return now - lastPing > threshold;
}

#if defined(TG_INTERNAL_BUILD)

static volatile NSTimeInterval TGWatchdogLastPing = 0;
static NSTimeInterval TGWatchdogThreshold = TGMainThreadWatchdogThreshold;
static void (^TGWatchdogLogStack)(void);

void TGMainThreadWatchdogInstall(NSTimeInterval threshold, void (^logStack)(void)) {
	TGWatchdogThreshold = threshold;
	TGWatchdogLogStack = [logStack copy];
	TGWatchdogLastPing = [NSDate timeIntervalSinceReferenceDate];
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		dispatch_source_t ping = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
			dispatch_get_main_queue());
		dispatch_source_set_timer(ping, dispatch_walltime(NULL, 0),
			50 * NSEC_PER_MSEC, 10 * NSEC_PER_MSEC);
		dispatch_source_set_event_handler(ping, ^{
			TGWatchdogLastPing = [NSDate timeIntervalSinceReferenceDate];
		});
		dispatch_resume(ping);
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
			while (1) {
				@autoreleasepool {
					NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
					if (TGMainThreadWatchdogShouldReport(now, TGWatchdogLastPing,
							TGWatchdogThreshold)) {
						void (^log)(void) = TGWatchdogLogStack;
						if (log)
							log();
						TGWatchdogLastPing = now;
					}
				}
				usleep(50000);
			}
		});
	});
}

#else

void TGMainThreadWatchdogInstall(NSTimeInterval threshold, void (^logStack)(void)) {
	(void)threshold;
	(void)logStack;
}

#endif
