#import "TGSavedMessagesTagCell.h"
#import "TGSavedMessagesTagData.h"
#import "TGTheme.h"
#import "TGHexColour.h"

static const CGFloat kTagsGlyphSide = 40.0f;
static const CGFloat kTagsTextOrigin = 49.0f;
static const CGFloat kTagsRightInset = 9.0f;
static const CGFloat kTagsBadgeHeight = 21.0f;

static CGFloat TGTagsRetinaPixel(void) {
	return [UIScreen mainScreen].scale > 1.0f ? 0.5f : 0.0f;
}

static UIImage *TGTagsBadgeImage(void) {
	UIImage *image = [UIImage imageNamed:@"DialogListUnreadBadge.png"];
	if (!image)
		return nil;
	return [image stretchableImageWithLeftCapWidth:13 topCapHeight:10];
}

@interface TGSavedMessagesTagCell ()

@property (nonatomic, strong) UILabel *glyphLabel;
@property (nonatomic, strong) UIImageView *glyphImageView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIImageView *badgeView;
@property (nonatomic, strong) UILabel *badgeLabel;

@end

@implementation TGSavedMessagesTagCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		_glyphLabel = [[UILabel alloc] initWithFrame:
				CGRectMake(5, 5, kTagsGlyphSide, kTagsGlyphSide)];
		_glyphLabel.backgroundColor = [UIColor clearColor];
		_glyphLabel.font = [UIFont systemFontOfSize:28];
		_glyphLabel.textAlignment = NSTextAlignmentCenter;
		[self.contentView addSubview:_glyphLabel];

		_glyphImageView = [[UIImageView alloc] initWithFrame:
				CGRectMake(5, 5, kTagsGlyphSide, kTagsGlyphSide)];
		_glyphImageView.contentMode = UIViewContentModeScaleAspectFit;
		_glyphImageView.hidden = YES;
		[self.contentView addSubview:_glyphImageView];

		_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [UIFont systemFontOfSize:19];
		[self.contentView addSubview:_titleLabel];

		_subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_subtitleLabel.backgroundColor = [UIColor clearColor];
		_subtitleLabel.font = [UIFont systemFontOfSize:13 + TGTagsRetinaPixel()];
		_subtitleLabel.textColor = TGColourFromHex(0x888888);
		[self.contentView addSubview:_subtitleLabel];

		_badgeView = [[UIImageView alloc] initWithFrame:CGRectZero];
		_badgeView.image = TGTagsBadgeImage();
		[self.contentView addSubview:_badgeView];

		_badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_badgeLabel.backgroundColor = [UIColor clearColor];
		_badgeLabel.font = [UIFont boldSystemFontOfSize:14];
		_badgeLabel.textColor = [UIColor whiteColor];
		_badgeLabel.textAlignment = NSTextAlignmentCenter;
		_badgeLabel.shadowColor = TGColourFromHex(0x8091a6);
		_badgeLabel.shadowOffset = CGSizeMake(0, -1);
		[self.contentView addSubview:_badgeLabel];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGSavedMessagesTagData *tag = (TGSavedMessagesTagData *)data;
	[[TGTheme shared] styleCell:self];
	self.glyphLabel.text = tag.glyph;
	self.glyphImageView.image = tag.glyphImage;
	self.glyphImageView.hidden = tag.glyphImage == nil;
	self.titleLabel.text = tag.title;
	self.titleLabel.textColor = [[TGTheme shared] primaryTextColour];
	self.subtitleLabel.text = tag.subtitle;
	self.badgeLabel.text = tag.badge;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGRect bounds = self.contentView.bounds;
	CGFloat width = bounds.size.width;

	self.glyphLabel.frame = CGRectMake(5, 5, kTagsGlyphSide, kTagsGlyphSide);
	self.glyphImageView.frame = self.glyphLabel.frame;

	CGFloat badgeWidth = 0;
	if (self.badgeLabel.text.length) {
		CGSize size = [self.badgeLabel.text sizeWithFont:self.badgeLabel.font];
		badgeWidth = floor(size.width) + 10;
		if (badgeWidth < 27)
			badgeWidth = 27;
		CGFloat badgeY = floor((bounds.size.height - kTagsBadgeHeight) / 2);
		CGRect badgeFrame = CGRectMake(width - kTagsRightInset - badgeWidth, badgeY,
			badgeWidth, kTagsBadgeHeight);
		self.badgeView.frame = badgeFrame;
		self.badgeLabel.frame = CGRectMake(badgeFrame.origin.x,
			badgeY + 2 + TGTagsRetinaPixel(), badgeWidth, 17);
		self.badgeView.hidden = self.badgeView.image == nil;
		self.badgeLabel.hidden = NO;
		badgeWidth += kTagsRightInset + 6;
	} else {
		self.badgeView.hidden = YES;
		self.badgeLabel.hidden = YES;
	}

	CGFloat textWidth = width - kTagsTextOrigin - kTagsRightInset - badgeWidth;
	if (textWidth < 40)
		textWidth = 40;

	if (self.subtitleLabel.text.length) {
		self.titleLabel.frame = CGRectMake(kTagsTextOrigin, 5, textWidth, 24);
		self.subtitleLabel.frame = CGRectMake(kTagsTextOrigin + 1,
			28 + TGTagsRetinaPixel(), textWidth, 18);
	} else {
		self.titleLabel.frame = CGRectMake(kTagsTextOrigin,
			floor((bounds.size.height - 24) / 2), textWidth, 24);
		self.subtitleLabel.frame = CGRectZero;
	}
}

@end
