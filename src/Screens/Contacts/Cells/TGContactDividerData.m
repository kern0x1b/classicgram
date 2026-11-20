#import "TGContactDividerData.h"
#import "TGContactDividerCell.h"

@implementation TGContactDividerData

+ (instancetype)dataWithTitle:(NSString *)title groupIndex:(NSInteger)groupIndex leading:(BOOL)leading {
	TGContactDividerData *data = [[TGContactDividerData alloc] init];
	data.title = title;
	data.first = groupIndex == 0 && !leading;
	return data;
}

- (Class)slotCellClass {
	return TGContactDividerCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGContactDividerData.class])
		return NO;
	TGContactDividerData *other = (TGContactDividerData *)slotData;
	return self.first == other.first && [self.title isEqual:other.title];
}

@end
