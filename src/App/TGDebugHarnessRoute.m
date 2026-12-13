#import "TGDebugHarnessRoute.h"
#import "TGDebugScheme.h"

static NSString *const TGDebugHarnessCommandHosts[] = {
	@"alert", @"archive", @"back", @"badgetest", @"bgstatus", @"bridgecounts",
	@"captureframes", @"chatindex", @"clearpositions", @"code", @"compose",
	@"composerstate", @"counts", @"dayplate", @"device", @"dumpcode",
	@"faults", @"gifpicker", @"hangup", @"hold", @"holdrow",
	@"i18n", @"launchimage", @"layoutcache", @"lazyframeworks", @"mem",
	@"memflush", @"password", @"perflog", @"phone", @"pinnedmenu",
	@"pollupdate", @"profile", @"regions", @"savedscope", @"screenshot",
	@"scroll", @"scrollmaster", @"scrollrow", @"scrollrun", @"search",
	@"signup", @"snackbar", @"snapshotfill", @"stacks", @"stacksatlaunch",
	@"symdump", @"tab", @"tap", @"tdlog", @"touch", @"type", @"where"
};

TGDebugHarnessRoute TGDebugHarnessRouteForURL(NSURL *url) {
	if (![[url scheme] isEqualToString:TG_DEBUG_SCHEME])
		return TGDebugHarnessRouteNone;

	NSString *host = [url host];
	if (!host.length)
		return TGDebugHarnessRouteNone;

	if ([host isEqualToString:@"stickers"]) {
		for (NSString *component in [url pathComponents])
			if (![component isEqualToString:@"/"] && component.length)
				return TGDebugHarnessRouteNone;
		return TGDebugHarnessRouteOpenStickers;
	}

	for (NSUInteger index = 0; index < sizeof(TGDebugHarnessCommandHosts) / sizeof(TGDebugHarnessCommandHosts[0]); index++)
		if ([host isEqualToString:TGDebugHarnessCommandHosts[index]])
			return TGDebugHarnessRouteCommand;

	return TGDebugHarnessRouteNone;
}
