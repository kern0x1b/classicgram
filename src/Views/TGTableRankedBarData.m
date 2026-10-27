#import "TGTableRankedBarData.h"

#import "TGTableRankedBarCell.h"

static BOOL TGTableRankedBarTextsEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

@implementation TGTableRankedBarData

+ (instancetype)dataWithName:(NSString *)name
					subtitle:(NSString *)subtitle
					   count:(NSString *)count
					fraction:(double)fraction
					  userId:(int64_t)userId {
	TGTableRankedBarData *data = [[self alloc] init];
	data->_name = [name copy];
	data->_subtitle = [subtitle copy];
	data->_count = [count copy];
	data->_fraction = fraction;
	data->_userId = userId;
	return data;
}

- (Class)slotCellClass {
	return [TGTableRankedBarCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableRankedBarData class]])
		return NO;
	TGTableRankedBarData *other = (TGTableRankedBarData *)data;
	return TGTableRankedBarTextsEqual(self.name, other.name)
		&& TGTableRankedBarTextsEqual(self.subtitle, other.subtitle)
		&& TGTableRankedBarTextsEqual(self.count, other.count)
		&& self.fraction == other.fraction
		&& self.userId == other.userId;
}

@end
