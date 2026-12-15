#import "TGTableChatRowCell.h"
#import "TGEmojiLabel.h"

#import "TGEmoji.h"
#import "TGHexColour.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGLocalizedLayout.h"
#import "TGTableChatRowData.h"
#import "TGTheme.h"

static const CGFloat kTGTableChatAvatarSide = 56.0f;
static const CGFloat kTGTableContactAvatarSide = 40.0f;

static UIImage *TGTableChatStretchImage(NSString *name, int leftCap) {
	UIImage *raw = [UIImage imageNamed:name];
	return [raw stretchableImageWithLeftCapWidth:leftCap topCapHeight:0];
}

@interface TGTableChatRowCell ()

@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *titleSecondLabel;
@property (nonatomic, strong) UILabel *previewLabel;
@property (nonatomic, strong) UILabel *dateLabel;
@property (nonatomic, strong) UIImageView *groupIconView;
@property (nonatomic, strong) UIImageView *pinIconView;
@property (nonatomic, strong) UIImageView *arrowView;
@property (nonatomic, assign) BOOL compact;

@end

@implementation TGTableChatRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	_avatarView = [[UIImageView alloc] init];
	_avatarView.backgroundColor = [UIColor clearColor];
	_avatarView.contentMode = UIViewContentModeScaleAspectFill;
	_avatarView.clipsToBounds = YES;
	[self.contentView addSubview:_avatarView];

	_titleLabel = [[TGEmojiLabel alloc] init];
	_titleLabel.backgroundColor = [UIColor clearColor];
	_titleLabel.textColor = [[TGTheme shared] primaryTextColour];
	_titleLabel.highlightedTextColor = [UIColor whiteColor];
	[self.contentView addSubview:_titleLabel];

	_titleSecondLabel = [[TGEmojiLabel alloc] init];
	_titleSecondLabel.backgroundColor = [UIColor clearColor];
	_titleSecondLabel.textColor = _titleLabel.textColor;
	_titleSecondLabel.highlightedTextColor = [UIColor whiteColor];
	[self.contentView addSubview:_titleSecondLabel];

	_groupIconView = [[UIImageView alloc] init];
	_groupIconView.backgroundColor = [UIColor clearColor];
	_groupIconView.hidden = YES;
	[self.contentView addSubview:_groupIconView];

	_pinIconView = [[UIImageView alloc] init];
	_pinIconView.backgroundColor = [UIColor clearColor];
	_pinIconView.hidden = YES;
	[self.contentView addSubview:_pinIconView];

	_arrowView = [[UIImageView alloc] initWithImage:TGLocalizedDirectionalImage([UIImage imageNamed:@"DialogListArrow.png"])];
	_arrowView.hidden = YES;
	[self.contentView addSubview:_arrowView];

	_previewLabel = [[TGEmojiLabel alloc] init];
	_previewLabel.backgroundColor = [UIColor clearColor];
	_previewLabel.textColor = [[TGTheme shared] secondaryTextColour];
	_previewLabel.highlightedTextColor = [UIColor whiteColor];
	_previewLabel.lineBreakMode = NSLineBreakByTruncatingTail;
	[self.contentView addSubview:_previewLabel];

	_dateLabel = [[UILabel alloc] init];
	_dateLabel.backgroundColor = [UIColor clearColor];
	_dateLabel.font = [UIFont systemFontOfSize:13];
	_dateLabel.textAlignment = NSTextAlignmentRight;
	_dateLabel.textColor = [UIColor colorWithRed:0x33 / 255.0f green:0x7a / 255.0f blue:0xcc / 255.0f alpha:1.0f];
	_dateLabel.highlightedTextColor = [UIColor whiteColor];
	[self.contentView addSubview:_dateLabel];

	self.backgroundView = [[UIImageView alloc] init];
	self.selectedBackgroundView = [[UIImageView alloc] init];

	self.accessoryType = UITableViewCellAccessoryNone;
	self.selectionStyle = UITableViewCellSelectionStyleBlue;
	[self applyStyle];
	return self;
}

- (void)setCompact:(BOOL)compact {
	if (_compact == compact)
		return;
	_compact = compact;
	[self applyStyle];
}

- (void)applyStyle {
	CGFloat retinaPixel = ([UIScreen mainScreen].scale > 1.0f) ? 0.5f : 0.0f;
	if (_compact) {
		self.titleLabel.font = [UIFont systemFontOfSize:19];
		self.titleSecondLabel.font = [UIFont boldSystemFontOfSize:19];
		self.titleLabel.textColor = [UIColor blackColor];
		self.titleSecondLabel.textColor = [UIColor blackColor];
		self.previewLabel.font = [UIFont systemFontOfSize:13 + retinaPixel];
		self.previewLabel.numberOfLines = 1;
	} else {
		self.titleLabel.font = [UIFont boldSystemFontOfSize:16];
		self.titleSecondLabel.font = self.titleLabel.font;
		self.titleLabel.textColor = [[TGTheme shared] primaryTextColour];
		self.titleSecondLabel.textColor = self.titleLabel.textColor;
		self.previewLabel.font = [UIFont systemFontOfSize:14];
		self.previewLabel.numberOfLines = 2;
	}
	self.dateLabel.hidden = _compact;

	UIImage *plate = TGTableChatStretchImage(_compact ? @"Cell102.png" : @"DialogListCell.png", 1);
	UIImage *platePressed = TGTableChatStretchImage(_compact ? @"CellHighlighted102.png" : @"DialogListCellHighlighted.png", 1);
	if ([self.backgroundView isKindOfClass:UIImageView.class])
		((UIImageView *)self.backgroundView).image = plate;
	if ([self.selectedBackgroundView isKindOfClass:UIImageView.class])
		((UIImageView *)self.selectedBackgroundView).image = platePressed;
	[self setNeedsLayout];
}

- (UIColor *)previewColourForStyle:(TGTableChatRowPreviewStyle)style {
	if (style == TGTableChatRowPreviewAccent)
		return [[TGTheme shared] accentColour];
	if (style == TGTableChatRowPreviewMuted)
		return TGColourFromHex(0x888888);
	return [[TGTheme shared] secondaryTextColour];
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGTableChatRowData *data = (TGTableChatRowData *)slotData;
	self.compact = data.compact;
	CGFloat side = data.compact ? kTGTableContactAvatarSide : kTGTableChatAvatarSide;

	self.titleLabel.text = data.title;
	self.titleSecondLabel.text = data.titleSecond;
	self.previewLabel.text = data.preview;
	self.previewLabel.textColor = [self previewColourForStyle:data.previewStyle];
	self.dateLabel.text = data.date;
	self.groupIconView.image = data.group ? [UIImage imageNamed:@"DialogListGroupChatIcon.png"] : nil;
	self.pinIconView.image = data.pinned ? [TGIcons menuGlyph:TGMenuGlyphPin] : nil;
	self.pinIconView.hidden = !data.pinned;
	self.arrowView.hidden = !data.disclosed;

	UIImage *photo = data.photo;
	if (!photo && data.saved)
		photo = [TGIcons savedMessagesAvatarOfSide:side];
	if (!photo)
		photo = [TGIcons avatarWithInitials:data.initials size:side colourId:data.colourId];
	self.avatarView.image = photo;

	self.accessoryType = data.checked ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat w = self.contentView.bounds.size.width;
	CGFloat h = self.contentView.bounds.size.height;

	CGRect selected = self.selectedBackgroundView.frame;
	selected.origin.y = -1;
	selected.size.height = self.bounds.size.height + 1;
	self.selectedBackgroundView.frame = selected;

	CGFloat side = _compact ? kTGTableContactAvatarSide : kTGTableChatAvatarSide;
	CGFloat inset = _compact ? 5 : 8;
	self.avatarView.frame = CGRectMake(inset, inset, side, side);
	self.avatarView.layer.cornerRadius = _compact ? 4 : 5;

	CGFloat left = _compact ? 54 : 73;
	CGFloat right = _compact ? 5 : 10;
	CGFloat width = w - left - right;
	if (width < 0)
		width = 0;

	if (_compact) {
		self.groupIconView.hidden = YES;
		self.dateLabel.frame = CGRectZero;

		CGFloat titleHeight = self.titleLabel.font.lineHeight;
		CGFloat subtitleHeight = self.previewLabel.font.lineHeight;
		CGFloat titleY;
		if (self.previewLabel.text.length == 0) {
			titleY = (CGFloat)(int)((CGFloat)(int)((h - titleHeight) / 2) - 1);
			self.previewLabel.frame = CGRectZero;
		} else {
			CGFloat retinaPixel = ([UIScreen mainScreen].scale > 1.0f) ? 0.5f : 0.0f;
			titleY = (CGFloat)(int)((h - titleHeight - subtitleHeight - 1) / 2);
			self.previewLabel.frame = CGRectMake(left + 1, titleY + titleHeight + retinaPixel, width, subtitleHeight);
		}

		CGFloat firstWidth = width;
		if (self.titleSecondLabel.text.length) {
			CGFloat cap = w - left - 5 - 14;
			if (cap < 0)
				cap = 0;
			firstWidth = [self.titleLabel.text sizeWithFont:self.titleLabel.font].width;
			if (firstWidth > cap)
				firstWidth = cap;
			CGFloat secondX = left + firstWidth + 4;
			CGFloat secondWidth = w - secondX;
			if (secondWidth < 0)
				secondWidth = 0;
			self.titleSecondLabel.frame = CGRectMake(secondX, titleY, secondWidth, titleHeight);
		} else {
			self.titleSecondLabel.frame = CGRectZero;
		}
		self.titleLabel.frame = CGRectMake(left, titleY, firstWidth, titleHeight);
		return;
	}

	self.titleSecondLabel.frame = CGRectZero;

	CGFloat dateWidth = (CGFloat)(int)[self.dateLabel.text sizeWithFont:self.dateLabel.font].width;
	CGFloat dateX = w - dateWidth - 9;
	self.dateLabel.frame = CGRectMake(dateX, 9, dateWidth, 15);

	CGFloat trailing = dateX;
	if (!self.pinIconView.hidden) {
		CGSize pinSize = self.pinIconView.image.size;
		self.pinIconView.frame = CGRectMake(trailing - pinSize.width - 5, 9 + (15 - pinSize.height) / 2.0f,
			pinSize.width, pinSize.height);
		trailing -= pinSize.width + 5;
	}
	if (!self.arrowView.hidden) {
		CGSize arrowSize = self.arrowView.image.size;
		self.arrowView.frame = CGRectMake(w - arrowSize.width - 6, 33, arrowSize.width, arrowSize.height);
	}

	CGFloat iconWidth = 0;
	if (self.groupIconView.image) {
		iconWidth = 21;
		self.groupIconView.hidden = NO;
		CGSize iconSize = self.groupIconView.image.size;
		self.groupIconView.frame = CGRectMake(left, 6 + 4, iconSize.width, iconSize.height);
	} else {
		self.groupIconView.hidden = YES;
	}

	CGFloat titleWidth = (CGFloat)(int)(trailing - 4 - 73 - 18) - iconWidth;
	if (titleWidth < 0)
		titleWidth = 0;
	self.titleLabel.frame = CGRectMake(left + iconWidth, 6, titleWidth, 20);

	CGFloat previewWidth = w - 73 - 10 - 16;
	if (previewWidth < 0)
		previewWidth = 0;
	self.previewLabel.frame = CGRectMake(left, 29, previewWidth, 40);
}

@end
