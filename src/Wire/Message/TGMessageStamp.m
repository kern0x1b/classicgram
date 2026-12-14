#import "TGMessageStamp.h"
#import "TDLib.h"
#import "TGDateUtils.h"
#import "TGStrings.h"

NSString *TGMessageStampText(TDMessage *message) {
	static NSMutableDictionary *stamps = nil;
	if (!stamps)
		stamps = [NSMutableDictionary dictionary];

	BOOL edited = message.editDate > 0;
	long long minute = (long long)floor(message.date / 60.0);
	NSNumber *key = @(edited ? -minute - 1 : minute);
	NSString *known = stamps[key];
	if (known)
		return known;

	NSString *stamp = [TGDateUtils stringForShortTime:(int)(minute * 60)];
	if (edited)
		stamp = TGStr_Chat_PrivateMessageEditTimestamp_Date(stamp);
	if (stamps.count > 2048)
		[stamps removeAllObjects];
	stamps[key] = stamp;
	return stamp;
}

NSString *TGMessageCompactCountText(long long count) {
	if (count >= 1000000) {
		long long remainder = (count % 1000000) / 100000;
		return remainder
			? [NSString stringWithFormat:@"%lld.%lldM", count / 1000000, remainder]
			: [NSString stringWithFormat:@"%lldM", count / 1000000];
	}
	if (count >= 1000) {
		long long remainder = (count % 1000) / 100;
		return remainder
			? [NSString stringWithFormat:@"%lld.%lldK", count / 1000, remainder]
			: [NSString stringWithFormat:@"%lldK", count / 1000];
	}
	return [NSString stringWithFormat:@"%lld", count];
}
