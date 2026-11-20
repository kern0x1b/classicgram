#import "TGSearchCalendarFields.h"
#import "TGDateUtils.h"

NSString *TGSearchCalendarDayTitle(NSDictionary *model) {
	NSNumber *date = model[@"date"];
	return date ? [TGDateUtils stringForFullDate:(int)[date integerValue]] : @"";
}

NSString *TGSearchCalendarDayDetail(NSDictionary *model) {
	NSInteger count = [model[@"count"] integerValue];
	NSString *detail = [NSString stringWithFormat:@"%d", (int)count];
	NSNumber *position = model[@"position"];
	if (position)
		detail = [NSString stringWithFormat:@"%@  #%d", detail, (int)[position integerValue] + 1];
	return detail;
}
