#import "TGTableStickerTilesRowData.h"

#import "TGTableStickerTilesRowCell.h"

@implementation TGTableStickerTileItem

@end

@implementation TGTableStickerTilesRowData

+ (instancetype)dataWithSlot:(TGTableStickerTilesRowData *)slot {
	return slot;
}

- (Class)slotCellClass {
	return [TGTableStickerTilesRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableStickerTilesRowData class]])
		return NO;
	TGTableStickerTilesRowData *other = (TGTableStickerTilesRowData *)data;
	if (self.tiles.count != other.tiles.count)
		return NO;
	for (NSUInteger i = 0; i < self.tiles.count; i++) {
		TGTableStickerTileItem *item = self.tiles[i];
		TGTableStickerTileItem *otherItem = other.tiles[i];
		if (item.itemId != otherItem.itemId || item.image != otherItem.image)
			return NO;
		if (!(item.emoji == otherItem.emoji || [item.emoji isEqualToString:otherItem.emoji]))
			return NO;
	}
	return YES;
}

@end
