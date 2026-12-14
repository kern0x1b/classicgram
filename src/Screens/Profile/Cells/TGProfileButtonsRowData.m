#import "TGProfileButtonsRowData.h"
#import "TGProfileButtonsCell.h"

static BOOL TGProfileButtonsTextIsEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

@implementation TGProfileButtonsRowData

+ (instancetype)dataWithData:(id)data {
	return data;
}

- (Class)slotCellClass {
	return [TGProfileButtonsCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGProfileButtonsRowData class]])
		return NO;
	TGProfileButtonsRowData *other = (TGProfileButtonsRowData *)data;
	return self.leftAction == other.leftAction
		&& TGProfileButtonsTextIsEqual(self.leftTitle, other.leftTitle)
		&& self.leftEnabled == other.leftEnabled
		&& self.rightAction == other.rightAction
		&& TGProfileButtonsTextIsEqual(self.rightTitle, other.rightTitle)
		&& self.rightEnabled == other.rightEnabled;
}

@end
