#import "TGTableChartData.h"

#import "TGTableChartCell.h"

static BOOL TGTableChartTextsEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

@implementation TGTableChartData

+ (instancetype)dataWithPoints:(NSArray *)points leftDate:(NSString *)leftDate rightDate:(NSString *)rightDate {
	return [self dataWithPoints:points leftDate:leftDate rightDate:rightDate inset:0];
}

+ (instancetype)dataWithPoints:(NSArray *)points leftDate:(NSString *)leftDate rightDate:(NSString *)rightDate inset:(CGFloat)inset {
	TGTableChartData *data = [[self alloc] init];
	data->_points = [points copy];
	data->_leftDate = [leftDate copy];
	data->_rightDate = [rightDate copy];
	data->_inset = inset;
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
		&& TGTableChartTextsEqual(self.rightDate, other.rightDate)
		&& self.inset == other.inset;
}

@end
