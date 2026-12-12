#import "TGTopicColourSwatchData.h"

#import "TGTopicColourSwatchCell.h"

@implementation TGTopicColourSwatchData

+ (instancetype)dataWithSelectedIndex:(NSInteger)selectedIndex
							   colours:(NSArray *)colours
							   changed:(void (^)(NSInteger index))changed {
	TGTopicColourSwatchData *data = [[self alloc] init];
	data->_selectedIndex = selectedIndex;
	data->_colours = [colours copy];
	data->_changed = [changed copy];
	return data;
}

- (Class)slotCellClass {
	return [TGTopicColourSwatchCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTopicColourSwatchData class]])
		return NO;
	TGTopicColourSwatchData *other = (TGTopicColourSwatchData *)data;
	return self.selectedIndex == other.selectedIndex && [self.colours isEqualToArray:other.colours];
}

@end
