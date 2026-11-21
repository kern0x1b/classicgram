#import "TGTableStickerTrendRowData.h"

#import "TGTableStickerTrendRowCell.h"

@implementation TGTableStickerTrendRowData

+ (instancetype)dataWithSlot:(TGTableStickerTrendRowData *)slot {
	return slot;
}

- (Class)slotCellClass {
	return [TGTableStickerTrendRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableStickerTrendRowData class]])
		return NO;
	TGTableStickerTrendRowData *other = (TGTableStickerTrendRowData *)data;
	if (self.setId != other.setId || self.buttonEnabled != other.buttonEnabled)
		return NO;
	if (!(self.title == other.title || [self.title isEqualToString:other.title]))
		return NO;
	if (!(self.countText == other.countText || [self.countText isEqualToString:other.countText]))
		return NO;
	if (!(self.buttonTitle == other.buttonTitle || [self.buttonTitle isEqualToString:other.buttonTitle]))
		return NO;
	if (self.covers.count != other.covers.count)
		return NO;
	for (NSUInteger i = 0; i < self.covers.count; i++) {
		if (self.covers[i] != other.covers[i])
			return NO;
	}
	return YES;
}

@end
