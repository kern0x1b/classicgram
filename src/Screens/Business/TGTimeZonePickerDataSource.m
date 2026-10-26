#import "TGTimeZonePickerDataSource.h"
#import "TGTableRow.h"

static NSString *TGTimeZoneOffsetText(NSTimeZone *zone) {
	NSInteger seconds = zone.secondsFromGMT;
	NSInteger hours = seconds / 3600;
	NSInteger minutes = labs(seconds % 3600) / 60;
	return minutes == 0
		? [NSString stringWithFormat:@"UTC%+ld", (long)hours]
		: [NSString stringWithFormat:@"UTC%+ld:%02ld", (long)hours, (long)minutes];
}

@implementation TGTimeZonePickerDataSource

- (instancetype)init {
	self = [super init];
	if (self)
		self.timeZoneIds = [[NSTimeZone knownTimeZoneNames] sortedArrayUsingSelector:@selector(compare:)];
	return self;
}

- (NSArray *)zoneRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSString *identifier in self.timeZoneIds) {
		NSTimeZone *zone = [NSTimeZone timeZoneWithName:identifier];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier
			title:identifier
			detail:zone ? TGTimeZoneOffsetText(zone) : @""
			copyable:NO];
		row.action = ^{
			if (self.onPick)
				self.onPick(identifier);
		};
		[rows addObject:[row checkedWhen:[identifier isEqualToString:self.selectedTimeZoneId]]];
	}
	return rows;
}

@end
