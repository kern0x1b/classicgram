#import "TGEditProfileHintCell.h"
#import "TGEditProfileHintData.h"

@implementation TGEditProfileHintCell {
	UILabel *_label;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self == nil)
		return nil;

	self.selectionStyle = UITableViewCellSelectionStyleNone;
	self.backgroundColor = [UIColor clearColor];

	_label = [[UILabel alloc] initWithFrame:CGRectZero];
	_label.font = [UIFont boldSystemFontOfSize:14];
	_label.textAlignment = NSTextAlignmentCenter;
	_label.backgroundColor = [UIColor clearColor];
	_label.numberOfLines = 1;
	[self.contentView addSubview:_label];

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.contentView.bounds.size;
	_label.frame = CGRectMake(10, 7, size.width - 20, size.height - 8);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGEditProfileHintData *data = (TGEditProfileHintData *)slotData;
	_label.text = data.text;
	_label.textColor = data.colour;
}

@end
