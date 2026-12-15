#import "TGSearchCategoryHeaderData.h"
#import "TGSearchCategoryHeaderCell.h"
#import "TGStrings.h"

@implementation TGSearchCategoryHeaderData

+ (instancetype)dataWithTitle:(NSString *)title first:(BOOL)first clear:(TGSearchClear)clear {
	TGSearchCategoryHeaderData *data = [self dataWithTitle:title first:first quiet:NO];
	data.clear = clear;
	if (clear != TGSearchClearNone)
		data.actionTitle = TGStr_WebSearch_RecentSectionClear();
	return data;
}

- (Class)slotCellClass {
	return [TGSearchCategoryHeaderCell class];
}

@end
