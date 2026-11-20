#import "TGPollOptionRow.h"
#import "TGPollOptionCell.h"

@implementation TGPollOptionRow

+ (instancetype)dataWithModel:(TGPollOptionRow *)model changed:(void (^)(NSInteger value))changed {
	model.changed = changed;
	return model;
}

- (Class)slotCellClass {
	return [TGPollOptionCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGPollOptionRow class]])
		return NO;
	TGPollOptionRow *other = (TGPollOptionRow *)data;
	return self.position == other.position && self.checked == other.checked && self.showsCheck == other.showsCheck &&
		[self.text isEqualToString:other.text] && [self.placeholder isEqualToString:other.placeholder];
}

@end
