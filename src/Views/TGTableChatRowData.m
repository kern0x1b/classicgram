#import "TGTableChatRowData.h"

#import "TGTableChatRowCell.h"

static BOOL TGTableChatRowTextEqual(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation TGTableChatRowData

+ (instancetype)dataWithRow:(TGTableChatRowData *)row {
	return row;
}

- (Class)slotCellClass {
	return [TGTableChatRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableChatRowData class]])
		return NO;
	TGTableChatRowData *other = (TGTableChatRowData *)data;
	return TGTableChatRowTextEqual(self.title, other.title)
		&& TGTableChatRowTextEqual(self.titleSecond, other.titleSecond)
		&& TGTableChatRowTextEqual(self.preview, other.preview)
		&& TGTableChatRowTextEqual(self.date, other.date)
		&& TGTableChatRowTextEqual(self.initials, other.initials)
		&& self.photo == other.photo
		&& self.colourId == other.colourId
		&& self.previewStyle == other.previewStyle
		&& self.compact == other.compact
		&& self.group == other.group
		&& self.saved == other.saved
		&& self.checked == other.checked
			&& self.pinned == other.pinned
			&& self.disclosed == other.disclosed;
}

@end
