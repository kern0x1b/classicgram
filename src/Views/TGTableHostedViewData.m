#import "TGTableHostedViewData.h"

#import "TGTableHostedViewCell.h"

@implementation TGTableHostedViewData

- (Class)slotCellClass {
	return [TGTableHostedViewCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableHostedViewData class]])
		return NO;
	TGTableHostedViewData *other = (TGTableHostedViewData *)data;
	return self.hostedView == other.hostedView && self.height == other.height;
}

@end
