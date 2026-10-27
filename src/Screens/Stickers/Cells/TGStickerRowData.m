#import "TGStickerRowData.h"
#import "TGStickerRowCell.h"

@implementation TGStickerRowData

- (Class)slotCellClass {
	return TGStickerRowCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGStickerRowData.class])
		return NO;
	TGStickerRowData *other = (TGStickerRowData *)slotData;
	return [self.emoji isEqual:other.emoji] && self.pending == other.pending &&
		[self.path isEqual:other.path] && [self.uniqueId isEqual:other.uniqueId] &&
		self.thumbFileId == other.thumbFileId;
}

@end
