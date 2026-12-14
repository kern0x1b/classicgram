#include "TGDateUtils.h"
#include "TGDateDayDifference.h"
#import "TGStrings.h"
#include "TGLocalization.h"
#include <time.h>

static bool value_dateHas12hFormat = false;
static __strong NSString *value_amSymbol = @"AM";
static __strong NSString *value_pmSymbol = @"PM";

static NSString *(*const monthNameGenShortAccessors[])(void) = {
	TGStr_Month_ShortJanuary, TGStr_Month_ShortFebruary, TGStr_Month_ShortMarch, TGStr_Month_ShortApril,
	TGStr_Month_ShortMay, TGStr_Month_ShortJune, TGStr_Month_ShortJuly, TGStr_Month_ShortAugust,
	TGStr_Month_ShortSeptember, TGStr_Month_ShortOctober, TGStr_Month_ShortNovember, TGStr_Month_ShortDecember
};
static NSString *(*const monthNameAccessors[])(void) = {
	TGStr_Month_January, TGStr_Month_February, TGStr_Month_March, TGStr_Month_April,
	TGStr_Month_May, TGStr_Month_June, TGStr_Month_July, TGStr_Month_August,
	TGStr_Month_September, TGStr_Month_October, TGStr_Month_November, TGStr_Month_December
};
static NSString *(*const weekdayNameAccessors[])(void) = {
	TGStr_Weekday_Monday, TGStr_Weekday_Tuesday, TGStr_Weekday_Wednesday, TGStr_Weekday_Thursday,
	TGStr_Weekday_Friday, TGStr_Weekday_Saturday, TGStr_Weekday_Sunday
};
static NSString *(*const weekdayNameShortAccessors[])(void) = {
	TGStr_Weekday_ShortMonday, TGStr_Weekday_ShortTuesday, TGStr_Weekday_ShortWednesday,
	TGStr_Weekday_ShortThursday, TGStr_Weekday_ShortFriday, TGStr_Weekday_ShortSaturday,
	TGStr_Weekday_ShortSunday
};

static char value_date_separator = '.';
static bool value_monthFirst = false;

static bool TGDateUtilsInitialized = false;
static void initializeTGDateUtils() {
	NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
	[dateFormatter setLocale:[NSLocale currentLocale]];
	[dateFormatter setDateStyle:NSDateFormatterNoStyle];
	[dateFormatter setTimeStyle:NSDateFormatterMediumStyle];
	[dateFormatter setTimeZone:[NSTimeZone localTimeZone]];
	NSString *dateString = [dateFormatter stringFromDate:[NSDate date]];
	NSRange amRange = [dateString rangeOfString:[dateFormatter AMSymbol]];
	NSRange pmRange = [dateString rangeOfString:[dateFormatter PMSymbol]];
	value_dateHas12hFormat = !(amRange.location == NSNotFound && pmRange.location == NSNotFound);
	if ([dateFormatter AMSymbol].length)
		value_amSymbol = [dateFormatter AMSymbol];
	if ([dateFormatter PMSymbol].length)
		value_pmSymbol = [dateFormatter PMSymbol];

	dateString = [NSDateFormatter dateFormatFromTemplate:@"MdY" options:0 locale:[NSLocale currentLocale]];
	if ([dateString rangeOfString:@"."].location != NSNotFound)
		value_date_separator = '.';
	else if ([dateString rangeOfString:@"/"].location != NSNotFound)
		value_date_separator = '/';
	else if ([dateString rangeOfString:@"-"].location != NSNotFound)
		value_date_separator = '-';

	if ([dateString rangeOfString:[NSString stringWithFormat:@"M%cd", value_date_separator]].location != NSNotFound)
		value_monthFirst = true;

	TGDateUtilsInitialized = true;
}

static inline bool dateHas12hFormat() {
	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	return value_dateHas12hFormat;
}

bool TGUse12hDateFormat() {
	return dateHas12hFormat();
}

static inline NSString *weekdayNameShort(int number) {
	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	if (number < 0) number = 0;
	if (number > 6) number = 6;
	number = (number == 0) ? 6 : number - 1;
	return weekdayNameShortAccessors[number]();
}

static inline NSString *weekdayNameFull(int number) {
	number -= 1;
	if (number < 0)
		number = 6;
	if (number > 6)
		number = 6;
	return weekdayNameAccessors[number]();
}

static inline NSString *monthNameFull(int number) {
	if (number < 0)
		number = 0;
	if (number > 11)
		number = 11;
	return monthNameAccessors[number]();
}

static inline NSString *monthNameGenShort(int number) {
	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	if (number < 0) number = 0;
	if (number > 11) number = 11;
	return monthNameGenShortAccessors[number]();
}

static NSString *clockText(struct tm timeinfo) {
	if (dateHas12hFormat()) {
		if (timeinfo.tm_hour < 12)
			return [[NSString alloc] initWithFormat:@"%d:%02d %@",
				timeinfo.tm_hour == 0 ? 12 : timeinfo.tm_hour, timeinfo.tm_min, value_amSymbol];
		return [[NSString alloc] initWithFormat:@"%d:%02d %@",
			(timeinfo.tm_hour - 12 == 0) ? 12 : (timeinfo.tm_hour - 12), timeinfo.tm_min, value_pmSymbol];
	}
	return [[NSString alloc] initWithFormat:@"%02d:%02d", timeinfo.tm_hour, timeinfo.tm_min];
}

static NSString *shortAbsoluteDate(struct tm timeinfo) {
	if (value_monthFirst)
		return [[NSString alloc] initWithFormat:@"%d%c%d%c%02d", timeinfo.tm_mon + 1, value_date_separator, timeinfo.tm_mday, value_date_separator, timeinfo.tm_year - 100];
	return [[NSString alloc] initWithFormat:@"%d%c%02d%c%02d", timeinfo.tm_mday, value_date_separator, timeinfo.tm_mon + 1, value_date_separator, timeinfo.tm_year - 100];
}

@implementation TGDateUtils

+ (NSString *)stringForShortTime:(int)time {
	time_t t = time;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);

	return clockText(timeinfo);
}

+ (NSString *)stringForDialogTime:(int)time {
	time_t t = time;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);

	return [[NSString alloc] initWithFormat:@"%@ %d", monthNameGenShort(timeinfo.tm_mon), timeinfo.tm_mday];
}

+ (NSString *)stringForDayOfMonth:(int)date dayOfMonth:(int *)dayOfMonth {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	if (dayOfMonth != NULL)
		*dayOfMonth = timeinfo.tm_mday;
	return [[NSString alloc] initWithFormat:@"%d %@", timeinfo.tm_mday, monthNameGenShort(timeinfo.tm_mon)];
}

+ (NSString *)stringForDayOfWeek:(int)date {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	return weekdayNameShort(timeinfo.tm_wday);
}

+ (NSString *)stringForMessageListDate:(int)date {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	time_t t_now = time(0);
	struct tm timeinfo_now;
	localtime_r(&t_now, &timeinfo_now);

	int dayDiff = TGDateDayDifference(timeinfo, timeinfo_now);
	if (dayDiff == 0)
		return [self stringForShortTime:date];
	if (dayDiff >= -6 && dayDiff <= -1)
		return weekdayNameShort(timeinfo.tm_wday);
	return shortAbsoluteDate(timeinfo);
}

+ (NSString *)stringForLastSeen:(int)date {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	time_t t_now = time(0);
	struct tm timeinfo_now;
	localtime_r(&t_now, &timeinfo_now);

	int dayDiff = TGDateDayDifference(timeinfo, timeinfo_now);
	if (dayDiff == 0 || dayDiff == -1) {
		return dayDiff == 0 ? TGStr_Time_TodayAt(clockText(timeinfo)) : TGStr_Time_YesterdayAt(clockText(timeinfo));
	}
	return shortAbsoluteDate(timeinfo);
}

+ (NSString *)stringForLastSeenShort:(int)date {
	return [self stringForLastSeen:date];
}

+ (NSString *)stringForRelativeLastSeen:(int)date {
	return [self stringForRelativeLastSeen:date now:time(0)];
}

+ (NSString *)stringForRelativeLastSeen:(int)date now:(time_t)now {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	time_t t_now = now;
	struct tm timeinfo_now;
	localtime_r(&t_now, &timeinfo_now);

	int dayDiff = TGDateDayDifference(timeinfo, timeinfo_now);
	int minutesDiff = (int)((t_now - date) / 60);
	int hoursDiff = (int)((t_now - date) / (60 * 60));

	if (dayDiff == 0 && hoursDiff <= 23) {
		if (minutesDiff < 1)
			return TGStr_Time_JustNow();
		if (minutesDiff < 60)
			return TGStr_Time_MinutesAgo(minutesDiff);
		return TGStr_Time_HoursAgo(hoursDiff);
	}
	if (dayDiff == 0 || dayDiff == -1)
		return [self stringForLastSeen:date];
	return shortAbsoluteDate(timeinfo);
}

+ (NSString *)stringForShortDate:(int)date {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	return shortAbsoluteDate(timeinfo);
}

+ (NSString *)stringForWeekday:(int)date {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	return weekdayNameFull(timeinfo.tm_wday);
}

+ (NSString *)stringForDateAndTime:(int)date {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	return [[NSString alloc] initWithFormat:@"%@ %@", shortAbsoluteDate(timeinfo),
		clockText(timeinfo)];
}

+ (NSString *)stringForMonthAndYear:(int)date {
	time_t t = date;
	struct tm parts;
	localtime_r(&t, &parts);
	return [[NSString alloc] initWithFormat:@"%@ %d", monthNameFull(parts.tm_mon),
		parts.tm_year + 1900];
}

+ (NSString *)stringForFullDate:(int)date {
	time_t t = date;
	struct tm parts;
	localtime_r(&t, &parts);
	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	NSString *month = monthNameFull(parts.tm_mon);
	if (value_monthFirst)
		return [[NSString alloc] initWithFormat:@"%@ %d, %d", month, parts.tm_mday,
			parts.tm_year + 1900];
	return [[NSString alloc] initWithFormat:@"%d %@ %d", parts.tm_mday, month,
		parts.tm_year + 1900];
}

+ (NSString *)stringForFullDateAndTime:(int)date {
	time_t t = date;
	struct tm parts;
	localtime_r(&t, &parts);
	return [[NSString alloc] initWithFormat:@"%@ %@", [self stringForFullDate:date],
		clockText(parts)];
}

+ (NSString *)stringForDayAndMonth:(int)date {
	time_t t = date;
	struct tm parts;
	localtime_r(&t, &parts);
	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	NSString *month = monthNameFull(parts.tm_mon);
	if (value_monthFirst)
		return [[NSString alloc] initWithFormat:@"%@ %d", month, parts.tm_mday];
	return [[NSString alloc] initWithFormat:@"%d %@", parts.tm_mday, month];
}

+ (NSString *)stringForShortTimeWithoutMarker:(int)date {
	time_t t = date;
	struct tm parts;
	localtime_r(&t, &parts);
	if (!dateHas12hFormat())
		return [[NSString alloc] initWithFormat:@"%02d:%02d", parts.tm_hour, parts.tm_min];
	int hour = parts.tm_hour % 12;
	return [[NSString alloc] initWithFormat:@"%d:%02d", hour == 0 ? 12 : hour, parts.tm_min];
}

+ (NSString *)stringForClockMarker:(int)date {
	if (!dateHas12hFormat())
		return @"";
	time_t t = date;
	struct tm parts;
	localtime_r(&t, &parts);
	return parts.tm_hour < 12 ? value_amSymbol : value_pmSymbol;
}

+ (NSString *)clockMarkerAm {
	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	return value_amSymbol;
}

+ (NSString *)clockMarkerPm {
	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	return value_pmSymbol;
}

+ (NSString *)shortWeekdayNameForTmWday:(int)wday {
	return weekdayNameShort(wday);
}

+ (NSString *)stringForDayDivider:(int)date now:(time_t)now {
	time_t t = date;
	struct tm parts;
	localtime_r(&t, &parts);
	struct tm nowParts;
	localtime_r(&now, &nowParts);

	if (parts.tm_year == nowParts.tm_year && parts.tm_yday == nowParts.tm_yday)
		return TGStr_Weekday_Today();

	if (!TGDateUtilsInitialized)
		initializeTGDateUtils();
	NSString *month = monthNameFull(parts.tm_mon);
	NSString *dayAndMonth = value_monthFirst
		? [[NSString alloc] initWithFormat:@"%@ %d", month, parts.tm_mday]
		: [[NSString alloc] initWithFormat:@"%d %@", parts.tm_mday, month];
	if (parts.tm_year == nowParts.tm_year)
		return dayAndMonth;
	return [[NSString alloc] initWithFormat:@"%@ %d", dayAndMonth, parts.tm_year + 1900];
}

+ (NSString *)stringForDayDivider:(int)date {
	return [self stringForDayDivider:date now:time(0)];
}

+ (NSString *)stringForUntil:(int)date {
	time_t t = date;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);
	time_t t_now = time(0);
	struct tm timeinfo_now;
	localtime_r(&t_now, &timeinfo_now);

	int dayDiff = TGDateDayDifference(timeinfo, timeinfo_now);
	if (dayDiff == 0 || dayDiff == 1) {
		return dayDiff == 0 ? TGStr_Time_TodayAt(clockText(timeinfo)) : TGStr_Time_TomorrowAt(clockText(timeinfo));
	}
	return shortAbsoluteDate(timeinfo);
}

+ (NSString *)localizedStringFromDate:(NSDate *)date dateStyle:(NSDateFormatterStyle)dateStyle timeStyle:(NSDateFormatterStyle)timeStyle {
	return [NSDateFormatter localizedStringFromDate:date dateStyle:dateStyle timeStyle:timeStyle];
}

+ (NSString *)stringForFormat:(NSString *)format date:(NSDate *)date {
	static NSMutableDictionary *formatters = nil;
	NSDateFormatter *formatter = nil;
	@synchronized(self) {
		if (!formatters)
			formatters = [NSMutableDictionary dictionary];
		formatter = formatters[format];
		if (!formatter) {
			formatter = [[NSDateFormatter alloc] init];
			formatter.dateFormat = format;
			formatters[format] = formatter;
		}
	}
	return [formatter stringFromDate:date];
}

@end
