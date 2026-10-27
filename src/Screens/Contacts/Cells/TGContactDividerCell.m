#import "TGContactDividerCell.h"
#import "TGContactDividerData.h"
#import "TGContactRowMetrics.h"
#import "TGHexColour.h"

@implementation TGContactDividerCell {
	UIImageView *_background;
	UILabel *_label;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	self.selectionStyle = UITableViewCellSelectionStyleNone;
	self.backgroundColor = [UIColor clearColor];
	self.contentView.clipsToBounds = NO;

	_background = [[UIImageView alloc] initWithFrame:CGRectZero];
	_background.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[self.contentView addSubview:_background];

	_label = [[UILabel alloc] initWithFrame:CGRectZero];
	_label.backgroundColor = [UIColor clearColor];
	_label.font = [UIFont boldSystemFontOfSize:15];
	_label.numberOfLines = 1;
	_label.textColor = [UIColor whiteColor];
	_label.shadowColor = TGColourFromHex(0x88929c);
	_label.shadowOffset = CGSizeMake(0, -1);
	[self.contentView addSubview:_label];

	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGContactDividerData *data = (TGContactDividerData *)slotData;
	UIImage *image = [UIImage imageNamed:(data.first ? @"CategoryDividerFirst" : @"CategoryDivider")];
	_background.image = image;
	_background.hidden = (image == nil);
	self.contentView.backgroundColor = image ? [UIColor clearColor] : TGColourFromHex(0xa8b0b8);
	_label.text = data.title;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width;
	_background.frame = CGRectMake(0, -1, width, kContactSectionHeight + 1);
	[_label sizeToFit];
	_label.frame = CGRectMake(10, 1, _label.frame.size.width, _label.frame.size.height);
}

@end
