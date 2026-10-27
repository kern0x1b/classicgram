#import "TGTableDiskUsageData.h"

#import "TGTableDiskUsageCell.h"

@implementation TGTableDiskUsageData

+ (instancetype)dataWithTotal:(long long)total free:(long long)free mine:(long long)mine {
	TGTableDiskUsageData *data = [[self alloc] init];
	data->_total = total;
	data->_free = free;
	data->_mine = mine;
	return data;
}

- (Class)slotCellClass {
	return [TGTableDiskUsageCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableDiskUsageData class]])
		return NO;
	TGTableDiskUsageData *other = (TGTableDiskUsageData *)data;
	return self.total == other.total && self.free == other.free && self.mine == other.mine;
}

@end
