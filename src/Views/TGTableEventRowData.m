#import "TGTableEventRowData.h"

#import "TGTableEventRowCell.h"

static BOOL TGTableEventTextEqual(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation TGTableEventRowData

- (Class)slotCellClass {
	return [TGTableEventRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableEventRowData class]])
		return NO;
	TGTableEventRowData *other = (TGTableEventRowData *)data;
	return TGTableEventTextEqual(self.title, other.title)
		&& TGTableEventTextEqual(self.body, other.body)
		&& TGTableEventTextEqual(self.date, other.date)
		&& TGTableEventTextEqual(self.initials, other.initials)
		&& self.colourId == other.colourId
		&& self.selectable == other.selectable;
}

@end
