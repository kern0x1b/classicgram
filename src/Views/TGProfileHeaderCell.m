#import "TGProfileHeaderCell.h"
#import "TGProfileHeaderData.h"
#import "TGAvatarRowImage.h"
#import "TGHexColour.h"
#import "TGTableAvatarLoader.h"
#import "TGTableKit.h"

static const CGFloat kTGProfileInset = 9;
static const CGFloat kTGProfileAvatarSide = 70;
static const CGFloat kTGProfileAvatarTop = 14;
static const CGFloat kTGProfileAvatarRadius = 10;
static const CGFloat kTGProfileNameTop = 24;
static const CGFloat kTGProfileNameHeight = 24;
static const CGFloat kTGProfileUserGap = 15;
static const CGFloat kTGProfileGroupGap = 13;
static const CGFloat kTGProfileUserStatusTop = 52;
static const CGFloat kTGProfileGroupStatusTop = 49;
static const CGFloat kTGProfileStatusHeight = 24;
static const CGFloat kTGProfileBadgeGap = 5;
static const CGFloat kTGProfileBadgeLeft = 20;
static const CGFloat kTGProfileBadgeSide = 18;
static const CGFloat kTGProfileDetailHeight = 16;
static const unsigned int kTGProfileNameColour = 0x222932;
static const unsigned int kTGProfileStatusColour = 0x6d7d90;
static const unsigned int kTGProfileShadowColour = 0xedf0f5;
static const unsigned int kTGProfileDangerColour = 0xc23c2e;
static const CGFloat kTGProfilePhotoSide = 24;

@implementation TGProfileHeaderCell {
	TGProfileHeaderData *_data;
	UIButton *_avatar;
	UIImageView *_overlay;
	UIButton *_photo;
	UILabel *_name;
	UILabel *_badgeLabel;
	UIImageView *_badgeView;
	UIView *_badgeAnimationView;
	UILabel *_status;
	UILabel *_detail;
	UIButton *_statusHit;
	TGAvatarRowImage *_imageSource;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];
		[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(avatarSourceChanged:) name:TGTableRowImageSourceDidChangeNotification object:nil];
		_avatar = [UIButton buttonWithType:UIButtonTypeCustom];
		_avatar.exclusiveTouch = YES;
		_avatar.imageView.contentMode = UIViewContentModeScaleAspectFill;
		_avatar.clipsToBounds = YES;
		_avatar.layer.cornerRadius = kTGProfileAvatarRadius;
		[_avatar addTarget:self action:@selector(avatarTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_avatar];
		UIImage *ringArt = [UIImage imageNamed:@"ProfileAvatarOverlay.png"];
		if (ringArt)
			ringArt = [ringArt stretchableImageWithLeftCapWidth:(NSInteger)(ringArt.size.width / 2) topCapHeight:(NSInteger)(ringArt.size.height / 2)];
		_overlay = [[UIImageView alloc] initWithImage:ringArt];
		_overlay.userInteractionEnabled = NO;
		[self.contentView addSubview:_overlay];
		_photo = [UIButton buttonWithType:UIButtonTypeCustom];
		_photo.exclusiveTouch = YES;
		_photo.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.4f];
		_photo.layer.cornerRadius = kTGProfilePhotoSide / 2;
		_photo.clipsToBounds = YES;
		[_photo addTarget:self action:@selector(photoTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_photo];
		_name = [[TGTableKit environment] headerNameLabelWithFrame:CGRectZero];
		_name.font = [UIFont boldSystemFontOfSize:19];
		_name.textColor = TGColourFromHex(kTGProfileNameColour);
		_name.shadowColor = [TGColourFromHex(kTGProfileShadowColour) colorWithAlphaComponent:0.28f];
		_name.shadowOffset = CGSizeMake(0, 1);
		_name.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_name];
		_badgeLabel = [[TGTableKit environment] headerNameLabelWithFrame:CGRectZero];
		_badgeLabel.font = [UIFont systemFontOfSize:17];
		_badgeLabel.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_badgeLabel];
		_badgeView = [[UIImageView alloc] initWithFrame:CGRectZero];
		_badgeView.contentMode = UIViewContentModeScaleAspectFit;
		_badgeView.hidden = YES;
		[self.contentView addSubview:_badgeView];
		_status = [[TGTableKit environment] headerStatusLabelWithFrame:CGRectZero];
		_status.font = [UIFont systemFontOfSize:14];
		_status.textColor = TGColourFromHex(kTGProfileStatusColour);
		_status.shadowColor = [TGColourFromHex(kTGProfileShadowColour) colorWithAlphaComponent:0.28f];
		_status.shadowOffset = CGSizeMake(0, 1);
		_status.backgroundColor = [UIColor clearColor];
		_status.userInteractionEnabled = YES;
		[self.contentView addSubview:_status];
		_detail = [[UILabel alloc] initWithFrame:CGRectZero];
		_detail.font = [UIFont systemFontOfSize:12];
		_detail.textColor = TGColourFromHex(kTGProfileStatusColour);
		_detail.backgroundColor = [UIColor clearColor];
		_detail.hidden = YES;
		[self.contentView addSubview:_detail];
		_statusHit = [UIButton buttonWithType:UIButtonTypeCustom];
		[_statusHit addTarget:self action:@selector(statusTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_statusHit];
	}
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)prepareForReuse {
	[super prepareForReuse];
	_data = nil;
	[_avatar setImage:nil forState:UIControlStateNormal];
	_name.text = nil;
	_badgeLabel.text = nil;
	[_badgeAnimationView removeFromSuperview];
	_badgeAnimationView = nil;
	_badgeView.image = nil;
	_status.text = nil;
	_detail.text = nil;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	_data = (TGProfileHeaderData *)slotData;
	self.hidden = _data.hidden;
	_imageSource = _data.chat
		? [TGAvatarRowImage chatAvatarWithChatId:_data.chatId]
		: [TGAvatarRowImage userAvatarWithUserId:_data.userId];
	_name.text = _data.title;
	_badgeLabel.text = _data.badge;
	UIColor *badgeColour = nil;
	if (_data.badgeTone == TGProfileBadgeToneAccent)
		badgeColour = [[TGTableKit environment] groupedActionColour];
	else if (_data.badgeTone == TGProfileBadgeToneDanger)
		badgeColour = TGColourFromHex(kTGProfileDangerColour);
	_badgeLabel.textColor = badgeColour ?: TGColourFromHex(kTGProfileNameColour);
	[_badgeAnimationView removeFromSuperview];
	_badgeAnimationView = _data.badgeAnimation;
	BOOL animated = _badgeAnimationView != nil;
	BOOL imaged = !animated && _data.badgeImage != nil;
	if (animated)
		[self.contentView addSubview:_badgeAnimationView];
	_badgeView.image = imaged ? _data.badgeImage : nil;
	_badgeView.hidden = !imaged;
	_badgeLabel.hidden = animated || imaged || _data.badge.length == 0;
	if (_data.statusDate > 0)
		[[TGTableKit environment] applyStatusDate:_data.statusDate toLabel:_status];
	else
		_status.text = _data.status;
	_status.hidden = _data.status.length == 0 && _data.statusDate <= 0;
	_detail.text = _data.detail;
	_detail.hidden = _data.detail.length == 0;
	_statusHit.hidden = _data.statusAction == nil;
	_photo.hidden = _data.photoAction == nil;
	[self updateAvatarImage:NO];
	[self setNeedsLayout];
}

- (void)avatarSourceChanged:(NSNotification *)notification {
	if (_imageSource && notification.object == _imageSource)
		[self updateAvatarImage:YES];
}

- (BOOL)avatarIsPlaceholder {
	TGTableAvatarLoader *loader = [TGTableAvatarLoader shared];
	return _data.chat
		? [loader imageIsPlaceholderForChatId:_data.chatId]
		: [loader imageIsPlaceholderForUserId:_data.userId];
}

- (void)updateAvatarImage:(BOOL)crossfade {
	UIImage *image = [_imageSource rowImageForTitle:_data.title];
	UIImage *previous = [_avatar imageForState:UIControlStateNormal];
	if (crossfade && previous && previous != image) {
		CATransition *fade = [CATransition animation];
		fade.duration = 0.2;
		fade.type = kCATransitionFade;
		[_avatar.layer addAnimation:fade forKey:@"avatarFade"];
	}
	[_avatar setImage:image forState:UIControlStateNormal];
	_overlay.hidden = !_data.ring || _overlay.image == nil || [self avatarIsPlaceholder];
}

- (void)avatarTapped {
	if (_data.avatarAction)
		_data.avatarAction();
}

- (void)photoTapped {
	if (_data.photoAction)
		_data.photoAction();
}

- (void)statusTapped {
	if (_data.statusAction)
		_data.statusAction();
}

- (UIView *)photoSourceView {
	return _avatar;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	if (!_data)
		return;
	CGFloat width = self.contentView.bounds.size.width;
	BOOL group = _data.variant == TGProfileHeaderVariantGroup;
	CGFloat gap = group ? kTGProfileGroupGap : kTGProfileUserGap;
	CGFloat labelLeft = kTGProfileInset + kTGProfileAvatarSide + gap;
	CGFloat textWidth = width - labelLeft - kTGProfileInset;
	_avatar.frame = CGRectMake(kTGProfileInset, kTGProfileAvatarTop, kTGProfileAvatarSide, kTGProfileAvatarSide);
	_overlay.frame = _avatar.frame;
	_photo.frame = CGRectMake(CGRectGetMaxX(_avatar.frame) - kTGProfilePhotoSide, CGRectGetMaxY(_avatar.frame) - kTGProfilePhotoSide, kTGProfilePhotoSide, kTGProfilePhotoSide);
	_name.frame = CGRectMake(labelLeft, kTGProfileNameTop, textWidth, kTGProfileNameHeight);
	CGFloat badgeX = labelLeft;
	if (_badgeLabel.text.length) {
		CGSize measured = [_name.text sizeWithFont:_name.font];
		CGFloat used = MIN(measured.width, textWidth);
		badgeX = labelLeft + used + kTGProfileBadgeGap;
		CGFloat limit = width - kTGProfileInset * 3;
		if (badgeX > limit)
			badgeX = limit;
	}
	CGSize badgeText = [_badgeLabel.text sizeWithFont:_badgeLabel.font];
	CGFloat badgeWidth = MAX(kTGProfileBadgeLeft, ceil(badgeText.width) + 4);
	CGFloat badgeTop = kTGProfileNameTop + (kTGProfileNameHeight - kTGProfileBadgeSide) / 2;
	_badgeLabel.frame = CGRectMake(badgeX, kTGProfileNameTop, badgeWidth, kTGProfileNameHeight);
	CGRect badgeFrame = CGRectMake(badgeX, badgeTop, kTGProfileBadgeSide, kTGProfileBadgeSide);
	_badgeView.frame = badgeFrame;
	_badgeAnimationView.frame = badgeFrame;
	CGFloat retina = [UIScreen mainScreen].scale > 1.5f ? 0.5f : 0.0f;
	CGFloat statusTop = group ? kTGProfileGroupStatusTop + retina : kTGProfileUserStatusTop;
	CGFloat statusX = group ? labelLeft + 1 : labelLeft;
	_status.frame = CGRectMake(statusX, statusTop, textWidth, kTGProfileStatusHeight);
	_statusHit.frame = _status.frame;
	_detail.frame = CGRectMake(statusX, CGRectGetMaxY(_status.frame) - 4, textWidth, kTGProfileDetailHeight);
}

@end
