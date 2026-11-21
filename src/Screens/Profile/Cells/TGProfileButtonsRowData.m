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
	return TGProfileButtonsTextIsEqual(self.leftKey, other.leftKey)
		&& TGProfileButtonsTextIsEqual(self.leftTitle, other.leftTitle)
		&& self.leftEnabled == other.leftEnabled
		&& TGProfileButtonsTextIsEqual(self.rightKey, other.rightKey)
		&& TGProfileButtonsTextIsEqual(self.rightTitle, other.rightTitle)
		&& self.rightEnabled == other.rightEnabled;
}

@end
