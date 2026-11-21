#import "TGTableStickerSetRowData.h"

#import "TGTableStickerSetRowCell.h"

@implementation TGTableStickerSetRowData

+ (instancetype)dataWithSetId:(int64_t)setId cover:(UIImage *)cover title:(NSString *)title countText:(NSString *)countText {
	TGTableStickerSetRowData *data = [[self alloc] init];
	data.setId = setId;
	data.cover = cover;
	data.title = title;
	data.countText = countText;
	return data;
}

+ (instancetype)dataWithSlot:(TGTableStickerSetRowData *)slot {
	return slot;
}

- (Class)slotCellClass {
	return [TGTableStickerSetRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableStickerSetRowData class]])
		return NO;
	TGTableStickerSetRowData *other = (TGTableStickerSetRowData *)data;
	return self.setId == other.setId
		&& self.cover == other.cover
		&& (self.title == other.title || [self.title isEqualToString:other.title])
		&& (self.countText == other.countText || [self.countText isEqualToString:other.countText])
		&& (self.buttonTitle == other.buttonTitle || [self.buttonTitle isEqualToString:other.buttonTitle])
		&& self.buttonEnabled == other.buttonEnabled
		&& self.buttonWide == other.buttonWide;
}

@end
