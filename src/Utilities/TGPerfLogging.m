#import "TGPerfLogging.h"

static volatile BOOL TGPerfLoggingOn = NO;
static NSMutableDictionary *TGPerfCounters = nil;

BOOL TGPerfLogging(void) {
	return TGPerfLoggingOn;
}

void TGSetPerfLogging(BOOL enabled) {
	TGPerfLoggingOn = enabled;
}

void TGPerfLog(NSString *format, ...) {
	if (!TGPerfLoggingOn)
		return;
	va_list arguments;
	va_start(arguments, format);
	NSString *message = [[NSString alloc] initWithFormat:format arguments:arguments];
	va_end(arguments);
	NSLog(@"PERF %@", message);
}

void TGPerfCount(NSString *name, NSInteger amount) {
	if (!TGPerfLoggingOn)
		return;
	if (!TGPerfCounters)
		TGPerfCounters = [NSMutableDictionary dictionary];
	NSInteger total = [TGPerfCounters[name] integerValue] + amount;
	TGPerfCounters[name] = @(total);
	NSLog(@"PERF count %@ +%ld total %ld", name, (long)amount, (long)total);
}
