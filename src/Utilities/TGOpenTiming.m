#import "TGOpenTiming.h"

#import <QuartzCore/QuartzCore.h>
#include <mach/mach.h>
#include <string.h>
#include <sys/sysctl.h>
#include <unistd.h>

static NSTimeInterval TGLaunchStarted = 0;
static NSTimeInterval TGOpenStarted = 0;
static BOOL TGOpenFrameSeen = NO;
static BOOL TGOpenSettledSeen = NO;
static unsigned long long TGResidentPeak = 0;
static TGOpenTimingFrameCapture TGFrameCapture = nil;

void TGOpenTimingSetFrameCapture(TGOpenTimingFrameCapture capture) {
	TGFrameCapture = [capture copy];
}

static void TGCaptureOpenFrame(NSString *name) {
	if (TGFrameCapture)
		TGFrameCapture(name);
}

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

unsigned long long TGResidentPeakBytes(void) {
	return TGResidentPeak;
}

double TGProcessCPUSeconds(void) {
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

void TGMarkFirstFrame(NSString *stage) {
	[CATransaction begin];
	[CATransaction setCompletionBlock:^{
		TGMarkLaunchStage(stage);
		TGCaptureOpenFrame(@"firstframe.png");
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

void TGMarkOpenFrame(NSString *stage) {
	if (TGOpenStarted <= 0 || TGOpenFrameSeen)
		return;
	TGOpenFrameSeen = YES;
	[CATransaction begin];
	[CATransaction setCompletionBlock:^{
		TGMarkOpenStage(stage);
		TGCaptureOpenFrame(@"openframe.png");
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
		TGCaptureOpenFrame(@"settledframe.png");
	}];
	[CATransaction commit];
}
