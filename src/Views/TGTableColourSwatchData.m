#import "TGTableColourSwatchData.h"

#import "TGTableColourSwatchCell.h"

@implementation TGTableColourSwatchData

+ (instancetype)dataWithSelectedColourId:(NSInteger)selectedColourId
								  colours:(NSArray *)colours
								   choose:(void (^)(NSInteger colourId))choose {
	TGTableColourSwatchData *data = [[self alloc] init];
	data->_selectedColourId = selectedColourId;
	data->_colours = [colours copy];
	data->_choose = [choose copy];
	return data;
}

+ (instancetype)dataWithSelectedColourId:(NSInteger)selectedColourId
								  colours:(NSArray *)colours
								  changed:(void (^)(NSInteger colourId))changed {
	return [self dataWithSelectedColourId:selectedColourId colours:colours choose:changed];
}

- (Class)slotCellClass {
	return [TGTableColourSwatchCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableColourSwatchData class]])
		return NO;
	TGTableColourSwatchData *other = (TGTableColourSwatchData *)data;
	return self.selectedColourId == other.selectedColourId && [self.colours isEqualToArray:other.colours];
}

@end
