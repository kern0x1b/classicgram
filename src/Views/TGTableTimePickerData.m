#import "TGTableTimePickerData.h"

#import "TGTableTimePickerCell.h"

@implementation TGTableTimePickerData

+ (instancetype)dataWithMinute:(NSInteger)minute changed:(void (^)(NSInteger minute))changed {
	TGTableTimePickerData *data = [[self alloc] init];
	data->_minute = minute;
	data->_changed = [changed copy];
	return data;
}

- (Class)slotCellClass {
	return [TGTableTimePickerCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableTimePickerData class]])
		return NO;
	return self.minute == ((TGTableTimePickerData *)data).minute;
}

@end
