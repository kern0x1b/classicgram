#import "TGSearchFilterData.h"

#import "TGSearchFilterCell.h"

@implementation TGSearchFilterData

- (Class)slotCellClass {
	return [TGSearchFilterCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGSearchFilterData class]])
		return NO;
	TGSearchFilterData *other = (TGSearchFilterData *)data;
	return self.strip == other.strip && self.height == other.height;
}

@end
