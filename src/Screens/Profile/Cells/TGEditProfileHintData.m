#import "TGEditProfileHintData.h"
#import "TGEditProfileHintCell.h"

@implementation TGEditProfileHintData

+ (instancetype)dataWithText:(NSString *)text colour:(UIColor *)colour {
	TGEditProfileHintData *data = [[TGEditProfileHintData alloc] init];
	data.text = text;
	data.colour = colour;
	return data;
}

- (Class)slotCellClass {
	return TGEditProfileHintCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGEditProfileHintData.class])
		return NO;
	TGEditProfileHintData *other = (TGEditProfileHintData *)slotData;
	return [self.text isEqual:other.text] && [self.colour isEqual:other.colour];
}

@end
