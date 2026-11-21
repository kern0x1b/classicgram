#import "TGTableMessageRowData.h"

#import "TGTableMessageRowCell.h"

static BOOL TGTableMessageRowTextEqual(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation TGTableMessageRowData

+ (instancetype)dataWithRow:(TGTableMessageRowData *)row {
	return row;
}

+ (instancetype)dataWithTitle:(NSString *)title text:(NSString *)text {
	TGTableMessageRowData *data = [[TGTableMessageRowData alloc] init];
	data.title = title;
	data.text = text;
	return data;
}

- (Class)slotCellClass {
	return [TGTableMessageRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableMessageRowData class]])
		return NO;
	TGTableMessageRowData *other = (TGTableMessageRowData *)data;
	return self.image == other.image
		&& TGTableMessageRowTextEqual(self.title, other.title)
		&& TGTableMessageRowTextEqual(self.text, other.text);
}

@end
