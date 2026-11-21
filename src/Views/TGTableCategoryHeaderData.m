#import "TGTableCategoryHeaderData.h"

#import "TGTableCategoryHeaderCell.h"

static BOOL TGTableCategoryHeaderTextEqual(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation TGTableCategoryHeaderData

+ (instancetype)dataWithTitle:(NSString *)title first:(BOOL)first quiet:(BOOL)quiet {
	TGTableCategoryHeaderData *data = [[TGTableCategoryHeaderData alloc] init];
	data.title = title;
	data.first = first;
	data.quiet = quiet;
	return data;
}

- (Class)slotCellClass {
	return [TGTableCategoryHeaderCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableCategoryHeaderData class]])
		return NO;
	TGTableCategoryHeaderData *other = (TGTableCategoryHeaderData *)data;
	return TGTableCategoryHeaderTextEqual(self.title, other.title)
		&& self.first == other.first
		&& self.quiet == other.quiet
			&& TGTableCategoryHeaderTextEqual(self.actionTitle, other.actionTitle);
}

@end
