#import "UGTableFormat.h"
#import "UGTableKit.h"

NSString *UGTableFormatDate(long long timestamp, NSString *missing) {
	if (timestamp <= 0)
		return missing;
	return [NSDateFormatter localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]
										  dateStyle:NSDateFormatterMediumStyle
										  timeStyle:NSDateFormatterNoStyle];
}

NSString *UGTableFormatRelativeAt(long long timestamp, long long now, NSString *missing) {
	if (timestamp <= 0)
		return missing;
	long long age = now - timestamp;
	if (age < 3600) {
		if (age < 60)
			return [[UGTableKit environment] localizedJustNow];
		return [[UGTableKit environment] localizedMinutesAgo:(NSInteger)(age / 60)];
	}
	if (age < 86400)
		return [[UGTableKit environment] localizedHoursAgo:(NSInteger)(age / 3600)];
	return UGTableFormatDate(timestamp, missing);
}

NSString *UGTableFormatRelative(long long timestamp, NSString *missing) {
	return UGTableFormatRelativeAt(timestamp, (long long)[[NSDate date] timeIntervalSince1970], missing);
}
