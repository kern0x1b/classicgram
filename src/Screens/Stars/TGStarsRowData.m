#import "TGStarsRowData.h"
#import "TGStarsRowCell.h"

static BOOL TGStarsRowValueIsEqual(id first, id second) {
	return first == second || [first isEqual:second];
}

@implementation TGStarsRowData

+ (instancetype)dataWithSlot:(TGStarsRowData *)slot {
	return slot;
}

- (Class)slotCellClass {
	return [TGStarsRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGStarsRowData class]])
		return NO;
	TGStarsRowData *other = (TGStarsRowData *)data;
	return self.style == other.style
		&& TGStarsRowValueIsEqual(self.title, other.title)
		&& TGStarsRowValueIsEqual(self.titleColour, other.titleColour)
		&& TGStarsRowValueIsEqual(self.detail, other.detail)
		&& TGStarsRowValueIsEqual(self.detailColour, other.detailColour)
		&& TGStarsRowValueIsEqual(self.avatar, other.avatar)
		&& TGStarsRowValueIsEqual(self.accessoryText, other.accessoryText)
		&& TGStarsRowValueIsEqual(self.accessoryColour, other.accessoryColour)
		&& self.selectable == other.selectable;
}

@end
