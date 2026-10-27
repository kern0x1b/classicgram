#import "TGMediaGridRowData.h"

@implementation TGMediaGridRowData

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
