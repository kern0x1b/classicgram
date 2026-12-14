#import "TGAutoDelete.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGAutoDelete

+ (NSArray *)autoDeleteLadder {
	NSArray *values = @[ @(0), @(1), @(2), @(5), @(10), @(30),
		@(60), @(3600), @(86400), @(604800) ];
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:values.count];
	for (NSNumber *value in values) {
		[out addObject:@{
			@"seconds" : value,
			@"title" : [self autoDeleteTitleForSeconds:[value integerValue]],
		}];
	}
	return out;
}


+ (NSString *)autoDeleteTitleForSeconds:(NSInteger)seconds {
	if (seconds <= 0)
		return TGStr_Profile_MessageLifetimeForever();
	if (seconds < 60) {
		return TGStr_MessageTimer_Seconds(seconds);
	}
	if (seconds < 3600) {
		NSInteger minutes = seconds / 60;
		return TGStr_MessageTimer_Minutes(minutes);
	}
	if (seconds < 86400) {
		NSInteger hours = seconds / 3600;
		return TGStr_MessageTimer_Hours(hours);
	}
	if (seconds < 604800) {
		NSInteger days = seconds / 86400;
		return TGStr_MessageTimer_Days(days);
	}
	NSInteger weeks = seconds / 604800;
	return TGStr_MessageTimer_Weeks(weeks);
}

@end
