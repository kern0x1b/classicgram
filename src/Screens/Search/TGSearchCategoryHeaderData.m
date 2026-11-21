#import "TGSearchCategoryHeaderData.h"
#import "TGSearchCategoryHeaderCell.h"
#import "TGStrings.h"

@implementation TGSearchCategoryHeaderData

+ (instancetype)dataWithTitle:(NSString *)title first:(BOOL)first clearable:(BOOL)clearable {
	TGSearchCategoryHeaderData *data = [self dataWithTitle:title first:first quiet:NO];
	if (clearable)
		data.actionTitle = TGStr_WebSearch_RecentSectionClear();
	return data;
}

- (Class)slotCellClass {
	return [TGSearchCategoryHeaderCell class];
}

@end
