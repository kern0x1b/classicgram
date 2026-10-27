#import "TGContactBannerData.h"
#import "TGContactBannerCell.h"

@implementation TGContactBannerData

+ (instancetype)dataWithTitle:(NSString *)title {
	TGContactBannerData *data = [[TGContactBannerData alloc] init];
	data.title = title;
	return data;
}

- (Class)slotCellClass {
	return TGContactBannerCell.class;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:TGContactBannerData.class])
		return NO;
	return [self.title isEqual:((TGContactBannerData *)slotData).title];
}

@end
