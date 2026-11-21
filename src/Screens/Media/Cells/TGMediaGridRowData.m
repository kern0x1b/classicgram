#import "TGMediaGridRowData.h"

@implementation TGMediaGridRowData

+ (instancetype)dataWithRow:(TGMediaGridRowData *)row {
	return row;
}

- (Class)slotCellClass {
	return [TGMediaGridCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGMediaGridRowData class]])
		return NO;
	TGMediaGridRowData *other = (TGMediaGridRowData *)data;
	return self.baseIndex == other.baseIndex
		&& self.gridDelegate == other.gridDelegate
		&& [self.items isEqualToArray:other.items];
}

@end
