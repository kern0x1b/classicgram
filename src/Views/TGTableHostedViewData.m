#import "TGTableHostedViewData.h"

#import "TGTableHostedViewCell.h"

@implementation TGTableHostedViewData

+ (instancetype)dataWithView:(UIView *)view height:(CGFloat)height {
	if (!view)
		return nil;
	TGTableHostedViewData *data = [[TGTableHostedViewData alloc] init];
	data.hostedView = view;
	data.height = height;
	return data;
}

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
