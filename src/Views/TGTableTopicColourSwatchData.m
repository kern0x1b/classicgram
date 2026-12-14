#import "TGTableTopicColourSwatchData.h"

#import "TGTableTopicColourSwatchCell.h"

@implementation TGTableTopicColourSwatchData

+ (instancetype)dataWithSelectedIndex:(NSInteger)selectedIndex
							   colours:(NSArray *)colours
							   changed:(void (^)(NSInteger index))changed {
	TGTableTopicColourSwatchData *data = [[self alloc] init];
	data->_selectedIndex = selectedIndex;
	data->_colours = [colours copy];
	data->_changed = [changed copy];
	return data;
}

- (Class)slotCellClass {
	return [TGTableTopicColourSwatchCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableTopicColourSwatchData class]])
		return NO;
	TGTableTopicColourSwatchData *other = (TGTableTopicColourSwatchData *)data;
	return self.selectedIndex == other.selectedIndex && [self.colours isEqualToArray:other.colours];
}

@end
