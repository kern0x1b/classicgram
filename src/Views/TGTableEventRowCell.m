#import "TGTableEventRowCell.h"
#import "TGEmojiLabel.h"

#import "TGEmoji.h"
#import "TGHexColour.h"
#import "TGIcons.h"
#import "TGTableEventRowData.h"
#import "TGTheme.h"

static const CGFloat kTGTableEventAvatarSide = 40.0f;
static const CGFloat kTGTableEventMinHeight = 51.0f;
static const CGFloat kTGTableEventTextOrigin = 49.0f;
static const CGFloat kTGTableEventRightInset = 10.0f;

static CGFloat TGTableEventRetinaPixel(void) {
	return [UIScreen mainScreen].scale > 1.0f ? 0.5f : 0.0f;
}

@interface TGTableEventRowCell ()

@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *bodyLabel;
@property (nonatomic, strong) UILabel *dateLabel;
@property (nonatomic, strong) UIView *hairline;

@end

@implementation TGTableEventRowCell

+ (UIFont *)bodyFont {
	return [UIFont systemFontOfSize:14];
}

+ (CGFloat)heightForText:(NSString *)text width:(CGFloat)width {
	CGFloat textWidth = width - kTGTableEventTextOrigin - kTGTableEventRightInset;
	if (textWidth < 40)
		textWidth = 40;
	CGSize size = [(text.length ? text : @" ") sizeWithFont:[self bodyFont]
		constrainedToSize:CGSizeMake(textWidth, 1000)
		lineBreakMode:NSLineBreakByWordWrapping];
	CGFloat height = 28 + size.height + 8;
	return height < kTGTableEventMinHeight ? kTGTableEventMinHeight : floor(height);
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	self.selectionStyle = UITableViewCellSelectionStyleNone;

	_avatarView = [[UIImageView alloc] initWithFrame:
			CGRectMake(5, 5, kTGTableEventAvatarSide, kTGTableEventAvatarSide)];
	[self.contentView addSubview:_avatarView];

	_nameLabel = [[TGEmojiLabel alloc] initWithFrame:CGRectZero];
	_nameLabel.backgroundColor = [UIColor clearColor];
	_nameLabel.font = [UIFont boldSystemFontOfSize:16];
	[self.contentView addSubview:_nameLabel];

	_dateLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	_dateLabel.backgroundColor = [UIColor clearColor];
	_dateLabel.font = [UIFont systemFontOfSize:13];
	_dateLabel.textAlignment = NSTextAlignmentRight;
	[self.contentView addSubview:_dateLabel];

	_bodyLabel = [[TGEmojiLabel alloc] initWithFrame:CGRectZero];
	_bodyLabel.backgroundColor = [UIColor clearColor];
	_bodyLabel.font = [TGTableEventRowCell bodyFont];
	_bodyLabel.numberOfLines = 0;
	_bodyLabel.lineBreakMode = NSLineBreakByWordWrapping;
	[self.contentView addSubview:_bodyLabel];

	_hairline = [[UIView alloc] initWithFrame:CGRectZero];
	[self.contentView addSubview:_hairline];

	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGTableEventRowData *data = (TGTableEventRowData *)slotData;

	self.backgroundColor = [UIColor whiteColor];
	self.contentView.backgroundColor = self.backgroundColor;

	self.nameLabel.text = data.title;
	self.nameLabel.textColor = TGColourFromHex(0x345f8f);

	self.bodyLabel.text = data.body;
	self.bodyLabel.textColor = TGColourFromHex(0x536c8c);

	self.dateLabel.text = data.date;
	self.dateLabel.textColor = TGColourFromHex(0x337acc);

	self.hairline.backgroundColor = [[TGTheme shared] separatorColour];
	self.selectionStyle = data.selectable ? UITableViewCellSelectionStyleBlue : UITableViewCellSelectionStyleNone;
	self.avatarView.image = [TGIcons avatarWithInitials:data.initials
												   size:kTGTableEventAvatarSide
											   colourId:data.colourId];
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGRect bounds = self.contentView.bounds;
	CGFloat width = bounds.size.width;

	self.avatarView.frame = CGRectMake(5, 5, kTGTableEventAvatarSide, kTGTableEventAvatarSide);

	CGSize dateSize = [self.dateLabel.text.length ? self.dateLabel.text : @" "
		sizeWithFont:self.dateLabel.font];
	CGFloat dateWidth = floor(dateSize.width) + 2;
	self.dateLabel.frame = CGRectMake(width - dateWidth - 9, 7 + TGTableEventRetinaPixel(),
		dateWidth, 15);

	CGFloat nameWidth = width - kTGTableEventTextOrigin - dateWidth - 9 - 6;
	if (nameWidth < 20)
		nameWidth = 20;
	self.nameLabel.frame = CGRectMake(kTGTableEventTextOrigin, 5, nameWidth, 20);

	CGFloat textWidth = width - kTGTableEventTextOrigin - kTGTableEventRightInset;
	if (textWidth < 40)
		textWidth = 40;
	CGSize bodySize = [self.bodyLabel.text.length ? self.bodyLabel.text : @" "
			 sizeWithFont:self.bodyLabel.font
		constrainedToSize:CGSizeMake(textWidth, 1000)
			lineBreakMode:NSLineBreakByWordWrapping];
	self.bodyLabel.frame = CGRectMake(kTGTableEventTextOrigin, 26 + TGTableEventRetinaPixel(),
		textWidth, floor(bodySize.height));

	CGFloat thickness = 1.0f / [UIScreen mainScreen].scale;
	self.hairline.frame = CGRectMake(kTGTableEventTextOrigin, bounds.size.height - thickness,
		width - kTGTableEventTextOrigin, thickness);
}

@end
