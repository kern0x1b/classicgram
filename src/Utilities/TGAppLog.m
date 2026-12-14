#import "TGAppLog.h"
#import <execinfo.h>
#import <fcntl.h>
#import <objc/runtime.h>
#import <signal.h>
#import <stdio.h>
#import <string.h>
#import <sys/ucontext.h>
#import <unistd.h>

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

static int TGCrashLogDescriptor = -1;

static void TGOpenCrashLog(void) {
	NSString *cache = [NSSearchPathForDirectoriesInDomains(
		NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
	NSString *path = [cache stringByAppendingPathComponent:@"crash.txt"];
	TGCrashLogDescriptor = open(path.UTF8String, O_WRONLY | O_CREAT | O_APPEND, 0644);
}

static void TGWriteCrashLine(const char *text) {
	if (TGCrashLogDescriptor < 0 || !text)
		return;
	write(TGCrashLogDescriptor, text, strlen(text));
	write(TGCrashLogDescriptor, "\n", 1);
}

static void TGLogUncaughtException(NSException *exception) {
	TGWriteCrashLine([[NSString stringWithFormat:@"CRASH exception %@: %@",
		exception.name, exception.reason] UTF8String]);
	for (NSString *frame in [exception callStackSymbols])
		TGWriteCrashLine([[NSString stringWithFormat:@"CRASH   %@", frame] UTF8String]);
	NSLog(@"CRASH exception %@: %@", exception.name, exception.reason);
	fflush(stderr);
}

static void TGWriteCrashRegisters(void *context) {
	if (!context)
		return;
	ucontext_t *uc = (ucontext_t *)context;
	if (!uc->uc_mcontext)
		return;
	char line[160];
#if defined(__arm64__)
	const int registerCount = 28;
#else
	const int registerCount = 12;
#endif
	for (int i = 0; i <= registerCount; i++) {
#if defined(__arm64__)
		unsigned long value = (unsigned long)uc->uc_mcontext->__ss.__x[i];
#else
		unsigned long value = (unsigned long)uc->uc_mcontext->__ss.__r[i];
#endif
		const char *name = NULL;
		if (value && (value & 0x3) == 0 && value > 0x1000) {
			Class cls = object_getClass((__bridge id)(void *)value);
			if (cls)
				name = class_getName(cls);
		}
		snprintf(line, sizeof(line), "CRASH r%-2d 0x%08lx %s", i, value, name ? name : "");
		TGWriteCrashLine(line);
	}
}

static void TGLogFatalSignal(int number, siginfo_t *info, void *context) {
	void *frames[64];
	int count = backtrace(frames, 64);
	char header[] = "CRASH signal 00";
	header[13] = (char)('0' + (number / 10) % 10);
	header[14] = (char)('0' + number % 10);
	TGWriteCrashLine(header);
	TGWriteCrashRegisters(context);
	if (TGCrashLogDescriptor >= 0)
		backtrace_symbols_fd(frames, count, TGCrashLogDescriptor);
	signal(number, SIG_DFL);
	raise(number);
}

static void TGInstallFatalSignalHandler(int number) {
	struct sigaction action;
	memset(&action, 0, sizeof(action));
	action.sa_sigaction = TGLogFatalSignal;
	action.sa_flags = SA_SIGINFO | SA_NODEFER | SA_ONSTACK;
	sigemptyset(&action.sa_mask);
	sigaction(number, &action, NULL);
}

void TGInstallCrashLogging(void) {
	TGOpenCrashLog();
	NSSetUncaughtExceptionHandler(&TGLogUncaughtException);
	TGInstallFatalSignalHandler(SIGSEGV);
	TGInstallFatalSignalHandler(SIGBUS);
	TGInstallFatalSignalHandler(SIGILL);
	TGInstallFatalSignalHandler(SIGABRT);
	TGInstallFatalSignalHandler(SIGTRAP);
}
