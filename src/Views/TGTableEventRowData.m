#import "TGTableEventRowData.h"

#import "TGTableEventRowCell.h"

static BOOL TGTableEventTextEqual(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation TGTableEventRowData

+ (instancetype)dataWithTitle:(NSString *)title body:(NSString *)body date:(NSString *)date initials:(NSString *)initials colourId:(int64_t)colourId selectable:(BOOL)selectable {
	TGTableEventRowData *data = [[TGTableEventRowData alloc] init];
	data.title = title;
	data.body = body;
	data.date = date;
	data.initials = initials;
	data.colourId = colourId;
	data.selectable = selectable;
	return data;
}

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
