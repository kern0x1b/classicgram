#import "TGMemorySampler.h"
#import "TGPerfLogging.h"
#import "TGPreferences.h"
#include <stdio.h>
#include <sys/sysctl.h>
#include <mach/mach.h>
#include <dlfcn.h>
#include <malloc/malloc.h>
#include <fcntl.h>
#include <sys/ucontext.h>
#include <unistd.h>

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

void TGLogMainStack(void) {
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
@interface TGSamplerTarget : NSObject
@end

@implementation TGSamplerTarget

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

@end

void TGStartMemorySampler(void) {
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		TGMainThreadPort = mach_thread_self();
		TGMainPingAt = [NSDate timeIntervalSinceReferenceDate];
		dispatch_async(dispatch_get_main_queue(), ^{
			[NSTimer scheduledTimerWithTimeInterval:0.05
											 target:[TGSamplerTarget class]
										   selector:@selector(tgPingMainThread)
										   userInfo:nil
											repeats:YES];
		});
		[NSThread detachNewThreadSelector:@selector(tgMemorySamplerLoop)
								 toTarget:[TGSamplerTarget class]
							   withObject:nil];
		[NSThread detachNewThreadSelector:@selector(tgStackSamplerLoop)
								 toTarget:[TGSamplerTarget class]
							   withObject:nil];
	});
}

void TGStartMemorySamplerIfRequested(void) {
	if ([TGPreferences stacksAtLaunch]) {
		TGStackSamplingOn = YES;
		TGSetPerfLogging(YES);
		TGStartMemorySampler();
	}
}
