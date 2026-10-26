#import "TGTableFormat.h"

NSString *TGTableFormatDate(long long timestamp, NSString *missing) {
	if (timestamp <= 0)
		return missing;
	return [NSDateFormatter localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]
										  dateStyle:NSDateFormatterMediumStyle
										  timeStyle:NSDateFormatterNoStyle];
}
