#import "TGOldChannelFields.h"
#import "TGStrings.h"

long long TGOldChannelId(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

NSString *TGOldChannelTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : TGStr_ChatList_UnnamedChat();
}

NSString *TGOldChannelInactivityText(NSTimeInterval date, NSDate *now) {
	if (date <= 0)
		return @"";
	NSCalendar *calendar = [NSCalendar currentCalendar];
	NSUInteger units = NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit;
	NSDateComponents *thenParts = [calendar components:units fromDate:[NSDate dateWithTimeIntervalSince1970:date]];
	NSDateComponents *nowParts = [calendar components:units fromDate:now];
	if (nowParts.year == thenParts.year && nowParts.month == thenParts.month) {
		NSInteger weeks = (NSInteger)round((nowParts.day - thenParts.day) / 7.0f);
		return TGStr_OldChannels_InactiveWeek(weeks);
	}
	if (nowParts.year == thenParts.year) {
		NSInteger months = nowParts.month - thenParts.month;
		return TGStr_OldChannels_InactiveMonth(months);
	}
	NSInteger years = nowParts.year - thenParts.year;
	if (nowParts.month - thenParts.month > 6)
		years += 1;
	return TGStr_OldChannels_InactiveYear(years);
}

NSString *TGOldChannelSubtitle(id isChannel, id memberCount, id lastActivityDate) {
	NSString *inactivity = TGOldChannelInactivityText([lastActivityDate doubleValue], [NSDate date]);
	if ([isChannel boolValue])
		return [TGStr_OldChannels_ChannelFormat() stringByAppendingString:inactivity];
	NSInteger members = [memberCount integerValue];
	if (members <= 0)
		return [TGStr_OldChannels_GroupEmptyFormat() stringByAppendingString:inactivity];
	return [NSString stringWithFormat:@"%@, %@", TGStr_OldChannels_GroupFormat(members), inactivity];
}
