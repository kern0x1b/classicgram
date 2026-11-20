#import "TGCallsItem.h"
#import "TGCallListCell.h"
#import "TGCallsItemBuilder.h"
#import "TGCallHistoryGroup.h"

static BOOL TGCallsItemValuesEqual(id first, id second) {
	return first == second || [first isEqual:second];
}

@implementation TGCallsItem

+ (instancetype)itemWithGroup:(TGCallHistoryGroup *)group photo:(UIImage *)photo {
	return [TGCallsItemBuilder itemFromGroup:group photo:photo];
}

- (instancetype)initWithNameText:(NSString *)nameText
					  nameColour:(UIColor *)nameColour
					   countText:(NSString *)countText
						dateText:(NSString *)dateText
					subtitleText:(NSString *)subtitleText
					  arrowImage:(UIImage *)arrowImage
					 avatarImage:(UIImage *)avatarImage {
	self = [super init];
	if (!self)
		return nil;

	_nameText = [nameText copy];
	_nameColour = nameColour;
	_countText = [countText copy];
	_dateText = [dateText copy];
	_subtitleText = [subtitleText copy];
	_arrowImage = arrowImage;
	_avatarImage = avatarImage;

	return self;
}

- (Class)slotCellClass {
	return [TGCallListCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:TGCallsItem.class])
		return NO;
	TGCallsItem *other = (TGCallsItem *)data;
	return TGCallsItemValuesEqual(self.nameText, other.nameText)
		&& TGCallsItemValuesEqual(self.nameColour, other.nameColour)
		&& TGCallsItemValuesEqual(self.countText, other.countText)
		&& TGCallsItemValuesEqual(self.dateText, other.dateText)
		&& TGCallsItemValuesEqual(self.subtitleText, other.subtitleText)
		&& TGCallsItemValuesEqual(self.arrowImage, other.arrowImage)
		&& TGCallsItemValuesEqual(self.avatarImage, other.avatarImage);
}

@end
