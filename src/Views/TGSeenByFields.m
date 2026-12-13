#import "TGSeenByFields.h"
#import "TGDateUtils.h"

long long TGSeenByUserId(id value) {
	return [value longLongValue];
}

NSString *TGSeenByName(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGSeenByTime(id value) {
	NSTimeInterval when = [value doubleValue];
	if (when <= 0)
		return @"";
	return [TGDateUtils localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:when]
										  dateStyle:NSDateFormatterNoStyle
										  timeStyle:NSDateFormatterShortStyle];
}
