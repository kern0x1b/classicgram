#import "TGTableMessageRowCell.h"

#import "TGTableMessageRowData.h"

static const CGFloat kTGTableMessageTextWidth = 232.0f;
static const CGFloat kTGTableMessageIconGap = 21.0f;
static const CGFloat kTGTableMessageTextGap = 8.0f;

@interface TGTableMessageRowCell ()

@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *bodyLabel;

@end

@implementation TGTableMessageRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	self.backgroundColor = [UIColor clearColor];
	self.contentView.backgroundColor = [UIColor clearColor];

	UIColor *grey = [UIColor colorWithRed:0x8b / 255.0f green:0x97 / 255.0f blue:0xa5 / 255.0f alpha:1.0f];

	_iconView = [[UIImageView alloc] init];
	[self.contentView addSubview:_iconView];

	_titleLabel = [[UILabel alloc] init];
	_titleLabel.backgroundColor = [UIColor clearColor];
	_titleLabel.textColor = grey;
	_titleLabel.font = [UIFont boldSystemFontOfSize:15];
	[self.contentView addSubview:_titleLabel];

	_bodyLabel = [[UILabel alloc] init];
	_bodyLabel.backgroundColor = [UIColor clearColor];
	_bodyLabel.textColor = grey;
	_bodyLabel.font = [UIFont systemFontOfSize:14];
	_bodyLabel.textAlignment = NSTextAlignmentCenter;
	_bodyLabel.lineBreakMode = NSLineBreakByWordWrapping;
	_bodyLabel.numberOfLines = 0;
	[self.contentView addSubview:_bodyLabel];

	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGTableMessageRowData *data = (TGTableMessageRowData *)slotData;
	self.iconView.image = data.image;
	self.titleLabel.text = data.title;
	self.bodyLabel.text = data.text;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = self.contentView.bounds.size.width;
	CGFloat height = self.contentView.bounds.size.height;
	CGSize iconSize = self.iconView.image ? self.iconView.image.size : CGSizeZero;
	CGSize titleSize = [self.titleLabel sizeThatFits:CGSizeMake(width, height)];
	BOOL hasBody = self.bodyLabel.text.length > 0;
	CGSize bodySize = hasBody ? [self.bodyLabel sizeThatFits:CGSizeMake(kTGTableMessageTextWidth, height)] : CGSizeZero;

	CGFloat titleTop = iconSize.height > 0 ? iconSize.height + kTGTableMessageIconGap : 0;
	CGFloat bodyTop = titleTop + titleSize.height + (hasBody ? kTGTableMessageTextGap : 0);
	CGFloat blockHeight = bodyTop + bodySize.height;
	CGFloat top = (CGFloat)(int)((height - blockHeight) / 2);

	self.iconView.frame = CGRectMake((CGFloat)(int)((width - iconSize.width) / 2), top, iconSize.width, iconSize.height);
	self.titleLabel.frame = CGRectMake((CGFloat)(int)((width - titleSize.width) / 2), top + titleTop, titleSize.width, titleSize.height);
	self.bodyLabel.frame = CGRectMake((CGFloat)(int)((width - bodySize.width) / 2), top + bodyTop, bodySize.width, bodySize.height);
}

@end
