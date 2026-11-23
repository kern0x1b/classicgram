#import "TGStickerRowData.h"
#import "TGStickerRowCell.h"

@implementation TGStickerRowData

+ (instancetype)dataWithEmoji:(NSString *)emoji pending:(BOOL)pending path:(NSString *)path uniqueId:(NSString *)uniqueId thumbFileId:(long long)thumbFileId {
	TGStickerRowData *data = [[TGStickerRowData alloc] init];
	data.emoji = emoji;
	data.pending = pending;
	data.path = path;
	data.uniqueId = uniqueId;
	data.thumbFileId = thumbFileId;
	return data;
}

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
