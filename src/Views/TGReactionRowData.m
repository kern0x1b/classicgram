#import "TGReactionRowData.h"
#import "TGReactionListCell.h"

@implementation TGReactionRowData

+ (instancetype)dataWithName:(NSString *)name emoji:(NSString *)emoji senderId:(int64_t)senderId photo:(UIImage *)photo {
	TGReactionRowData *data = [[self alloc] init];
	data.name = name;
	data.emoji = emoji;
	data.senderId = senderId;
	data.photo = photo;
	return data;
}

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
