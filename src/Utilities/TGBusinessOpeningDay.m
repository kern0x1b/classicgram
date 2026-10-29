#import "TGBusinessOpeningDay.h"
#import "TDLib.h"

static const NSInteger kTGBusinessMinutesPerDay = 24 * 60;

@implementation TGBusinessOpeningDay

+ (NSMutableArray<TGBusinessOpeningDay *> *)weekFromOpeningHours:(TDBusinessOpeningHours *)hours {
	NSMutableArray<TGBusinessOpeningDay *> *week = [NSMutableArray arrayWithCapacity:7];
	for (NSInteger index = 0; index < 7; index++) {
		TGBusinessOpeningDay *day = [[TGBusinessOpeningDay alloc] init];
		day.startMinute = 9 * 60;
		day.endMinute = 18 * 60;
		[week addObject:day];
	}
	for (TDBusinessOpeningHoursInterval *interval in hours.openingHours) {
		NSInteger start = interval.startMinute;
		NSInteger end = interval.endMinute;
		NSInteger startDay = start / kTGBusinessMinutesPerDay;
		if (startDay < 0 || startDay > 6 || end <= start)
			continue;
		NSInteger cursor = start;
		while (cursor < end) {
			NSInteger rawDay = cursor / kTGBusinessMinutesPerDay;
			NSInteger dayIndex = ((rawDay % 7) + 7) % 7;
			NSInteger segmentEnd = MIN(end, (rawDay + 1) * kTGBusinessMinutesPerDay);
			NSInteger relativeStart = cursor - rawDay * kTGBusinessMinutesPerDay;
			NSInteger relativeEnd = segmentEnd - rawDay * kTGBusinessMinutesPerDay;
			TGBusinessOpeningDay *day = week[(NSUInteger)dayIndex];
			day.intervalCount++;
			if (!day.open) {
				day.open = YES;
				day.startMinute = relativeStart;
				day.endMinute = relativeEnd;
			}
			cursor = segmentEnd;
		}
	}
	return week;
}

+ (BOOL)weekHasComplexSchedule:(NSArray<TGBusinessOpeningDay *> *)days {
	for (TGBusinessOpeningDay *day in days) {
		if (day.intervalCount > 1)
			return YES;
	}
	return NO;
}

+ (TDBusinessOpeningHours *)openingHoursFromWeek:(NSArray<TGBusinessOpeningDay *> *)days timeZoneId:(NSString *)timeZoneId {
	NSMutableArray<TDBusinessOpeningHoursInterval *> *intervals = [NSMutableArray array];
	NSInteger dayOffset = 0;
	for (TGBusinessOpeningDay *day in days) {
		if (day.open && day.endMinute > day.startMinute)
			[intervals addObject:[[TDBusinessOpeningHoursInterval alloc] initWithStartMinute:(int32_t)(dayOffset + day.startMinute)
																				   endMinute:(int32_t)(dayOffset + day.endMinute)]];
		dayOffset += kTGBusinessMinutesPerDay;
	}
	if (!intervals.count)
		return nil;
	return [[TDBusinessOpeningHours alloc] initWithTimeZoneId:timeZoneId openingHours:intervals];
}

@end
