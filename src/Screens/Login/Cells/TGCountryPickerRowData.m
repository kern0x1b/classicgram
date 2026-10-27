#import "TGCountryPickerRowData.h"
#import "TGCountryPickerRowCell.h"

@implementation TGCountryPickerRowData

+ (instancetype)dataWithTitle:(NSString *)title code:(NSString *)code reservesIndex:(BOOL)reservesIndex {
	TGCountryPickerRowData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_code = [code copy];
	data->_reservesIndex = reservesIndex;
	return data;
}

- (Class)slotCellClass {
	return [TGCountryPickerRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGCountryPickerRowData class]])
		return NO;
	TGCountryPickerRowData *other = (TGCountryPickerRowData *)data;
	return [self.title isEqualToString:other.title] && [self.code isEqualToString:other.code] &&
		self.reservesIndex == other.reservesIndex;
}

@end
