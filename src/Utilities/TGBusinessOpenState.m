#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"

static TGBusinessOpeningDay *TGBusinessDay(NSArray<TGBusinessOpeningDay *> *days, NSInteger weekday) {
	if (weekday < 0 || weekday >= (NSInteger)days.count)
		return nil;
	return days[(NSUInteger)weekday];
}

static NSString *TGBusinessClockText(NSInteger minuteOfDay) {
	return [NSString stringWithFormat:@"%02ld:%02ld",
			(long)(minuteOfDay / 60), (long)(minuteOfDay % 60)];
}

BOOL TGBusinessIsOpenAt(NSArray<TGBusinessOpeningDay *> *days, NSInteger weekday, NSInteger minuteOfDay) {
	TGBusinessOpeningDay *day = TGBusinessDay(days, weekday);
	if (!day.open)
		return NO;
	NSInteger start = day.startMinute;
	NSInteger end = day.endMinute;
	if (end <= start)
		return NO;
	return minuteOfDay >= start && minuteOfDay < end;
}

NSString *TGBusinessDayIntervalText(NSArray<TGBusinessOpeningDay *> *days, NSInteger weekday) {
	TGBusinessOpeningDay *day = TGBusinessDay(days, weekday);
	if (!day.open)
		return nil;
	NSInteger start = day.startMinute;
	NSInteger end = day.endMinute;
	if (end <= start)
		return nil;
	if (start == 0 && end >= 24 * 60)
		return @"";
	return [NSString stringWithFormat:@"%@ - %@",
			TGBusinessClockText(start), TGBusinessClockText(end % (24 * 60))];
}
