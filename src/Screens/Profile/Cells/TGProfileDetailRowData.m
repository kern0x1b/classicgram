#import "TGProfileDetailRowData.h"
#import "TGProfileDetailCell.h"
#import "TGProfileDetailItem.h"

static BOOL TGProfileDetailTextIsEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

@implementation TGProfileDetailRowData

+ (instancetype)dataWithData:(id)data {
	return data;
}

- (Class)slotCellClass {
	return [TGProfileDetailCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGProfileDetailRowData class]])
		return NO;
	TGProfileDetailRowData *other = (TGProfileDetailRowData *)data;
	return TGProfileDetailTextIsEqual(self.textToCopy, other.textToCopy)
		&& TGProfileDetailTextIsEqual(self.item.labelText, other.item.labelText)
		&& TGProfileDetailTextIsEqual(self.item.valueText, other.item.valueText)
		&& [self.item.valueTextColor isEqual:other.item.valueTextColor]
		&& self.item.showsDisclosure == other.item.showsDisclosure
		&& self.item.selectable == other.item.selectable
		&& self.item.interactionEnabled == other.item.interactionEnabled;
}

@end
