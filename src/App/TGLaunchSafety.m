#import "TGLaunchSafety.h"

static NSString *const TGUncleanLaunchesKey = @"tgUncleanLaunches";
const NSUInteger kUncleanLaunchLimit = 4;
const NSTimeInterval kUncleanLaunchWindow = 60.0;

void TGClearUncleanLaunches(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	if (![defaults objectForKey:TGUncleanLaunchesKey])
		return;
	[defaults removeObjectForKey:TGUncleanLaunchesKey];
	[defaults synchronize];
}

void TGNoteUncleanLaunch(void) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSArray *stored = [defaults arrayForKey:TGUncleanLaunchesKey];
	NSMutableArray *times = stored ? [stored mutableCopy] : [NSMutableArray array];
	[times addObject:@([NSDate timeIntervalSinceReferenceDate])];
	while (times.count > kUncleanLaunchLimit * 2)
		[times removeObjectAtIndex:0];
	[defaults setObject:times forKey:TGUncleanLaunchesKey];
	[defaults synchronize];
}

static BOOL TGLaunchSafeModeFlag = NO;

void TGRecordLaunchSafeMode(BOOL enabled) {
	TGLaunchSafeModeFlag = enabled;
}

BOOL TGLaunchSafeMode(void) {
	return TGLaunchSafeModeFlag;
}

BOOL TGShouldEnterSafeMode(void) {
	NSArray *times = [[NSUserDefaults standardUserDefaults] arrayForKey:TGUncleanLaunchesKey];
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	NSInteger recent = 0;
	for (NSNumber *stamp in times) {
		if (now - [stamp doubleValue] <= kUncleanLaunchWindow)
			recent++;
	}
	return recent >= kUncleanLaunchLimit;
}
