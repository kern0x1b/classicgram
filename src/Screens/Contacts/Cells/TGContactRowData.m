#import "TGContactRowData.h"
#import "TGContactRowCell.h"
#import "TGEmojiLabel.h"

@implementation TGContactRowData

- (Class)slotCellClass {
	return TGContactRowCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGContactRowData.class])
		return NO;
	TGContactRowData *other = (TGContactRowData *)slotData;
	return self.userId == other.userId
		&& self.primaryBold == other.primaryBold
		&& self.subtitleOnline == other.subtitleOnline
		&& self.subtitleFlagged == other.subtitleFlagged
		&& self.verified == other.verified
		&& self.closeFriend == other.closeFriend
		&& (self.primaryName == other.primaryName || [self.primaryName isEqual:other.primaryName])
		&& (self.secondaryName == other.secondaryName || [self.secondaryName isEqual:other.secondaryName])
		&& (self.subtitle == other.subtitle || [self.subtitle isEqual:other.subtitle])
		&& (self.premiumImage == other.premiumImage || [self.premiumImage isEqual:other.premiumImage])
		&& (self.avatar == other.avatar || [self.avatar isEqual:other.avatar])
		&& (self.photoFileId == other.photoFileId || [self.photoFileId isEqual:other.photoFileId]);
}

+ (instancetype)dataWithRow:(TGContactRowData *)row {
	return row;
}

@end

TGContactRowData *TGContactRowDataOfRow(TGContactRowData *row) {
	return row;
}
