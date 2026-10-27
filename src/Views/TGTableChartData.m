#import "TGTableChartData.h"

#import "TGTableChartCell.h"

static BOOL TGTableChartTextsEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

@implementation TGTableChartData

+ (instancetype)dataWithPoints:(NSArray *)points leftDate:(NSString *)leftDate rightDate:(NSString *)rightDate {
	TGTableChartData *data = [[self alloc] init];
	data->_points = [points copy] ?: @[];
	data->_leftDate = [leftDate copy];
	data->_rightDate = [rightDate copy];
	return data;
}

- (Class)slotCellClass {
	return [TGTableChartCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableChartData class]])
		return NO;
	TGTableChartData *other = (TGTableChartData *)data;
	return [self.points isEqualToArray:other.points]
		&& TGTableChartTextsEqual(self.leftDate, other.leftDate)
		&& TGTableChartTextsEqual(self.rightDate, other.rightDate);
}

@end
