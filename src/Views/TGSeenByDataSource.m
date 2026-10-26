#import "TGSeenByDataSource.h"
#import "TGSeenByStatusText.h"
#import "TGTableRow.h"

static NSString *TGSeenByTimeText(NSTimeInterval when) {
	if (when <= 0)
		return @"";
	return [NSDateFormatter localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:when]
										  dateStyle:NSDateFormatterNoStyle
										  timeStyle:NSDateFormatterShortStyle];
}

@implementation TGSeenByDataSource

- (BOOL)isLoading {
	return !self.loaded;
}

- (NSString *)statusText {
	if (self.viewers.count)
		return nil;
	return TGSeenByStatusText(self.unavailableReason);
}

- (NSArray *)viewerRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *viewer in self.viewers) {
		int64_t userId = [viewer[@"id"] longLongValue];
		NSString *name = [viewer[@"name"] isKindOfClass:[NSString class]] ? viewer[@"name"] : @"";
		NSString *identifier = [NSString stringWithFormat:@"seenBy.%lld", userId];
		NSString *when = TGSeenByTimeText([viewer[@"date"] doubleValue]);
		[rows addObject:[TGTableRow avatarRowWithIdentifier:identifier
			title:name
			subtitle:when
			userId:userId
			action:nil]];
	}
	return rows;
}

@end
