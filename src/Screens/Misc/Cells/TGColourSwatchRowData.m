#import "TGColourSwatchRowData.h"
#import "TGColourSwatchRowCell.h"

@implementation TGColourSwatchRowData

+ (instancetype)dataWithTitle:(NSString *)title rgb:(NSInteger)rgb chosen:(BOOL)chosen {
	TGColourSwatchRowData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_rgb = rgb;
	data->_chosen = chosen;
	return data;
}

@end

@implementation TGColourSwatchRowData (TGTableSlot)

- (Class)slotCellClass {
	return [TGColourSwatchRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGColourSwatchRowData class]])
		return NO;
	TGColourSwatchRowData *other = (TGColourSwatchRowData *)data;
	return (self.title == other.title || [self.title isEqualToString:other.title])
		&& self.rgb == other.rgb && self.chosen == other.chosen;
}

@end
