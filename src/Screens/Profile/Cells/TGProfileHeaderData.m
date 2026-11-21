#import "TGProfileHeaderData.h"
#import "TGProfileHeaderCell.h"

@implementation TGProfileHeaderData

+ (instancetype)dataWithView:(UIView *)view {
	TGProfileHeaderData *data = [[self alloc] init];
	data->_view = view;
	return data;
}

- (Class)slotCellClass {
	return [TGProfileHeaderCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	return [data isKindOfClass:[TGProfileHeaderData class]] && ((TGProfileHeaderData *)data).view == self.view;
}

@end
