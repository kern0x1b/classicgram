#import "TGTableFormat.h"
#import "TGStrings.h"

NSString *TGTableFormatDate(long long timestamp, NSString *missing) {
	if (timestamp <= 0)
		return missing;
	return [NSDateFormatter localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]
										  dateStyle:NSDateFormatterMediumStyle
										  timeStyle:NSDateFormatterNoStyle];
}

NSString *TGTableFormatRelativeAt(long long timestamp, long long now, NSString *missing) {
	if (timestamp <= 0)
		return missing;
	long long age = now - timestamp;
	if (age < 3600) {
		if (age < 60)
			return TGStr_Time_JustNow();
		return TGStr_Time_MinutesAgo((NSInteger)(age / 60));
	}
	if (age < 86400)
		return TGStr_Time_HoursAgo((NSInteger)(age / 3600));
	return TGTableFormatDate(timestamp, missing);
}

NSString *TGTableFormatRelative(long long timestamp, NSString *missing) {
	return TGTableFormatRelativeAt(timestamp, (long long)[[NSDate date] timeIntervalSince1970], missing);
}
