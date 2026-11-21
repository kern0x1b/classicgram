#import "TGProfileHeaderCell.h"
#import "TGProfileHeaderData.h"

@implementation TGProfileHeaderCell

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGProfileHeaderData *data = (TGProfileHeaderData *)slotData;
	for (UIView *view in self.contentView.subviews)
		[view removeFromSuperview];
	if (data.view)
		[self.contentView addSubview:data.view];
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.contentView.bounds.size;
	for (UIView *view in self.contentView.subviews)
		view.frame = CGRectMake(0, 0, size.width, size.height);
}

@end
