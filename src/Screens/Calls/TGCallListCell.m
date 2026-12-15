#import "TGCallListCell.h"
#import "TGCallListRowLayout.h"
#import "TGCallsRowText.h"
#import "TGCallsItem.h"
#import "TGEmoji.h"
#import "TGTheme.h"

static const CGFloat kCallAvatarLeft = 5.0f;
static const CGFloat kCallAvatarTop = 5.0f;

static UIImage *TGCallListCellStretch(NSString *name, int leftCap) {
	UIImage *raw = [UIImage imageNamed:name];
	if (!raw)
		return nil;
	return [raw stretchableImageWithLeftCapWidth:leftCap topCapHeight:0];
}

@implementation TGCallListCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	UIImage *plate = TGCallListCellStretch(@"Cell102.png", 1);
	UIImage *platePressed = TGCallListCellStretch(@"CellHighlighted102.png", 1);
	if (plate)
		self.backgroundView = [[UIImageView alloc] initWithImage:plate];
	if (platePressed)
		self.selectedBackgroundView = [[UIImageView alloc] initWithImage:platePressed];
	self.backgroundColor = [[TGTheme shared] listBackgroundColour];

	self.avatarView = [[UIImageView alloc] initWithFrame:
			CGRectMake(kCallAvatarLeft, kCallAvatarTop, kCallAvatarSide, kCallAvatarSide)];
	self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
	self.avatarView.clipsToBounds = YES;
	self.avatarView.layer.cornerRadius = 4.0f;
	[self.contentView addSubview:self.avatarView];

	self.nameLabel = [[TGEmojiLabel alloc] initWithFrame:CGRectZero];
	self.nameLabel.backgroundColor = [UIColor clearColor];
	self.nameLabel.font = [UIFont systemFontOfSize:19];
	self.nameLabel.highlightedTextColor = [UIColor whiteColor];
	self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
	[self.contentView addSubview:self.nameLabel];

	self.countLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.countLabel.backgroundColor = [UIColor clearColor];
	self.countLabel.font = [UIFont systemFontOfSize:19];
	self.countLabel.highlightedTextColor = [UIColor whiteColor];
	[self.contentView addSubview:self.countLabel];

	self.dateLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.dateLabel.backgroundColor = [UIColor clearColor];
	self.dateLabel.font = [UIFont systemFontOfSize:13];
	self.dateLabel.textColor = [[TGTheme shared] accentColour];
	self.dateLabel.highlightedTextColor = [UIColor whiteColor];
	self.dateLabel.textAlignment = NSTextAlignmentRight;
	[self.contentView addSubview:self.dateLabel];

	self.arrowView = [[UIImageView alloc] initWithFrame:CGRectZero];
	[self.contentView addSubview:self.arrowView];

	self.subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.subtitleLabel.backgroundColor = [UIColor clearColor];
	self.subtitleLabel.font = [UIFont systemFontOfSize:13.5f];
	self.subtitleLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.subtitleLabel.highlightedTextColor = [UIColor whiteColor];
	self.subtitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
	[self.contentView addSubview:self.subtitleLabel];

	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGCallsItem *item = (TGCallsItem *)data;
	self.nameLabel.text = item.nameText;
	self.nameLabel.textColor = item.nameColour;
	self.countLabel.text = item.countText;
	self.countLabel.textColor = item.nameColour;
	self.dateLabel.text = item.dateText;
	self.subtitleLabel.text = item.subtitleText;
	self.arrowView.image = item.arrowImage;
	self.avatarView.image = item.avatarImage;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGRect selectedFrame = self.selectedBackgroundView.frame;
	if (selectedFrame.size.width > 0) {
		selectedFrame.origin.y = -1;
		selectedFrame.size.height = self.frame.size.height + 1;
		self.selectedBackgroundView.frame = selectedFrame;
	}

	self.avatarView.frame = CGRectMake(kCallAvatarLeft, kCallAvatarTop,
		kCallAvatarSide, kCallAvatarSide);

	TGCallListRowInputs inputs;
	inputs.viewSize = self.contentView.frame.size;
	inputs.nameLineHeight = self.nameLabel.font.lineHeight;
	inputs.nameAscender = self.nameLabel.font.ascender;
	inputs.subtitleLineHeight = self.subtitleLabel.font.lineHeight;
	inputs.dateLineHeight = self.dateLabel.font.lineHeight;
	inputs.dateAscender = self.dateLabel.font.ascender;
	inputs.nameText = self.nameLabel.text;
	inputs.nameFont = self.nameLabel.font;
	inputs.hasDate = self.dateLabel.text.length > 0;
	inputs.dateTextWidth = inputs.hasDate ? [self.dateLabel.text sizeWithFont:self.dateLabel.font].width : 0;
	inputs.hasCount = self.countLabel.text.length > 0;
	inputs.countTextWidth = inputs.hasCount ? [self.countLabel.text sizeWithFont:self.countLabel.font].width : 0;
	inputs.hasArrow = self.arrowView.image != nil;

	TGCallListRowFrames frames = TGCallListRowLayoutMake(inputs, TGEmojiTextSize);
	self.dateLabel.frame = frames.dateFrame;
	self.nameLabel.frame = frames.nameFrame;
	self.countLabel.frame = frames.countFrame;
	self.arrowView.frame = frames.arrowFrame;
	self.subtitleLabel.frame = frames.subtitleFrame;
}

@end
