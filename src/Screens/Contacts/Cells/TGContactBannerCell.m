#import "TGContactBannerCell.h"
#import "TGContactBannerData.h"
#import "TGHexColour.h"

@implementation TGContactBannerCell {
	UILabel *_label;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	self.backgroundColor = TGColourFromHex(0xf3f6fa);

	_label = [[UILabel alloc] initWithFrame:CGRectZero];
	_label.backgroundColor = [UIColor clearColor];
	_label.font = [UIFont systemFontOfSize:12];
	_label.numberOfLines = 0;
	_label.textAlignment = NSTextAlignmentCenter;
	_label.textColor = TGColourFromHex(0x697487);
	[self.contentView addSubview:_label];

	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	_label.text = ((TGContactBannerData *)slotData).title;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.contentView.bounds.size;
	_label.frame = CGRectMake(14, 4, MAX(0.0f, size.width - 28), MAX(0.0f, size.height - 8));
}

@end
