#import "TGTableDiskUsageData.h"

#import "TGTableDiskUsageCell.h"

@implementation TGTableDiskUsageData

+ (instancetype)dataWithTotal:(long long)total free:(long long)free telegramBytes:(NSNumber *)telegramBytes {
	TGTableDiskUsageData *data = [[self alloc] init];
	data->_total = total;
	data->_free = free;
	data->_telegramBytes = telegramBytes;
	return data;
}

- (Class)slotCellClass {
	return [TGTableDiskUsageCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableDiskUsageData class]])
		return NO;
	TGTableDiskUsageData *other = (TGTableDiskUsageData *)data;
	BOOL sameTelegram = self.telegramBytes ? [self.telegramBytes isEqualToNumber:other.telegramBytes] : other.telegramBytes == nil;
	return self.total == other.total && self.free == other.free && sameTelegram;
}

@end
