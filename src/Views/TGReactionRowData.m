#import "TGReactionRowData.h"
#import "TGReactionListCell.h"

@implementation TGReactionRowData

- (Class)slotCellClass {
	return TGReactionListCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGReactionRowData.class])
		return NO;
	TGReactionRowData *other = (TGReactionRowData *)slotData;
	return self.senderId == other.senderId && self.photo == other.photo &&
		[self.name isEqual:other.name] && [self.emoji isEqual:other.emoji];
}

@end
