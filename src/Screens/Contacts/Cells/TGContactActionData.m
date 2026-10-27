#import "TGContactActionData.h"
#import "TGFlatActionCell.h"

@implementation TGContactActionData

+ (instancetype)dataWithTitle:(NSString *)title iconName:(NSString *)iconName iconOrigin:(CGPoint)iconOrigin {
	TGContactActionData *data = [[TGContactActionData alloc] init];
	data.title = title;
	data.iconName = iconName;
	data.iconOrigin = iconOrigin;
	return data;
}

- (Class)slotCellClass {
	return TGFlatActionCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGContactActionData.class])
		return NO;
	TGContactActionData *other = (TGContactActionData *)slotData;
	return [self.title isEqual:other.title]
		&& [self.iconName isEqual:other.iconName]
		&& CGPointEqualToPoint(self.iconOrigin, other.iconOrigin);
}

@end
