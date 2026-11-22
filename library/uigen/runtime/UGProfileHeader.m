#import "UGProfileHeader.h"
#import "UGHexColour.h"
#import "UGTableKit.h"

static const CGFloat kUGProfileInset = 9;
static const CGFloat kUGProfileAvatarSide = 70;
static const CGFloat kUGProfileAvatarTop = 14;
static const CGFloat kUGProfileAvatarRadius = 10;
static const CGFloat kUGProfileNameTop = 24;
static const CGFloat kUGProfileNameHeight = 24;
static const CGFloat kUGProfileUserGap = 15;
static const CGFloat kUGProfileGroupGap = 13;
static const CGFloat kUGProfileUserHeight = 86;
static const CGFloat kUGProfileGroupHeight = 89;
static const CGFloat kUGProfileUserStatusTop = 52;
static const CGFloat kUGProfileGroupStatusTop = 49;
static const CGFloat kUGProfileStatusHeight = 24;
static const CGFloat kUGProfileBadgeGap = 5;
static const CGFloat kUGProfileBadgeLeft = 20;
static const CGFloat kUGProfileBadgeSide = 18;
static const CGFloat kUGProfileDetailHeight = 16;
static const unsigned int kUGProfileNameColour = 0x222932;
static const unsigned int kUGProfileStatusColour = 0x6d7d90;
static const unsigned int kUGProfileShadowColour = 0xedf0f5;
static const unsigned int kUGProfileDangerColour = 0xc23c2e;
static const CGFloat kUGProfilePhotoSide = 24;

static BOOL UGProfileSameText(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

UGProfileBadgeTone UGProfileBadgeToneFromText(NSString *text) {
	if ([text isEqualToString:@"accent"])
		return UGProfileBadgeToneAccent;
	if ([text isEqualToString:@"danger"])
		return UGProfileBadgeToneDanger;
	return UGProfileBadgeToneNormal;
}

@implementation UGProfileHeaderData {
	CGFloat _baseHeight;
}

@synthesize height = _height;
@synthesize detail = _detail;

+ (instancetype)profileHeaderWithVariant:(UGProfileHeaderVariant)variant {
	UGProfileHeaderData *data = [[self alloc] init];
	data->_variant = variant;
	data.height = variant == UGProfileHeaderVariantGroup ? kUGProfileGroupHeight : kUGProfileUserHeight;
	data.ring = YES;
	return data;
}

- (void)setHeight:(CGFloat)height {
	_baseHeight = height;
	_height = height + (_detail.length ? kUGProfileDetailHeight : 0);
}

- (void)setDetail:(NSString *)detail {
	_detail = [detail copy];
	_height = _baseHeight + (_detail.length ? kUGProfileDetailHeight : 0);
}

- (Class)slotCellClass {
	return [UGProfileHeaderCell class];
}

- (BOOL)isEqualToSlotData:(id<UGTableSlotData>)slotData {
	if (![slotData isKindOfClass:[UGProfileHeaderData class]])
		return NO;
	UGProfileHeaderData *other = slotData;
	return self.variant == other.variant && self.userId == other.userId && self.chatId == other.chatId
		&& self.chat == other.chat && self.badgeTone == other.badgeTone && self.height == other.height
		&& self.ring == other.ring && self.badgeImage == other.badgeImage && self.badgeAnimation == other.badgeAnimation
		&& self.hidden == other.hidden && UGProfileSameText(self.title, other.title)
		&& UGProfileSameText(self.badge, other.badge) && UGProfileSameText(self.detail, other.detail)
		&& UGProfileSameText(self.status, other.status) && self.statusDate == other.statusDate;
}

@end

@implementation UGProfileHeaderCell {
	UGProfileHeaderData *_data;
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
}

@synthesize avatarSource = _avatarSource;

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];
		_avatar = [UIButton buttonWithType:UIButtonTypeCustom];
		_avatar.exclusiveTouch = YES;
		_avatar.imageView.contentMode = UIViewContentModeScaleAspectFill;
		_avatar.clipsToBounds = YES;
		_avatar.layer.cornerRadius = kUGProfileAvatarRadius;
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
		_photo.layer.cornerRadius = kUGProfilePhotoSide / 2;
		_photo.clipsToBounds = YES;
		[_photo addTarget:self action:@selector(photoTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_photo];
		_name = [[UGTableKit environment] headerNameLabelWithFrame:CGRectZero];
		_name.font = [UIFont boldSystemFontOfSize:19];
		_name.textColor = UGColourFromHex(kUGProfileNameColour);
		_name.shadowColor = [UGColourFromHex(kUGProfileShadowColour) colorWithAlphaComponent:0.28f];
		_name.shadowOffset = CGSizeMake(0, 1);
		_name.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_name];
		_badgeLabel = [[UGTableKit environment] headerNameLabelWithFrame:CGRectZero];
		_badgeLabel.font = [UIFont systemFontOfSize:17];
		_badgeLabel.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_badgeLabel];
		_badgeView = [[UIImageView alloc] initWithFrame:CGRectZero];
		_badgeView.contentMode = UIViewContentModeScaleAspectFit;
		_badgeView.hidden = YES;
		[self.contentView addSubview:_badgeView];
		_status = [[UGTableKit environment] headerStatusLabelWithFrame:CGRectZero];
		_status.font = [UIFont systemFontOfSize:14];
		_status.textColor = UGColourFromHex(kUGProfileStatusColour);
		_status.shadowColor = [UGColourFromHex(kUGProfileShadowColour) colorWithAlphaComponent:0.28f];
		_status.shadowOffset = CGSizeMake(0, 1);
		_status.backgroundColor = [UIColor clearColor];
		_status.userInteractionEnabled = YES;
		[self.contentView addSubview:_status];
		_detail = [[UILabel alloc] initWithFrame:CGRectZero];
		_detail.font = [UIFont systemFontOfSize:12];
		_detail.textColor = UGColourFromHex(kUGProfileStatusColour);
		_detail.backgroundColor = [UIColor clearColor];
		_detail.hidden = YES;
		[self.contentView addSubview:_detail];
		_statusHit = [UIButton buttonWithType:UIButtonTypeCustom];
		[_statusHit addTarget:self action:@selector(statusTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_statusHit];
	}
	return self;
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

- (void)configureWithSlotData:(id<UGTableSlotData>)slotData {
	_data = (UGProfileHeaderData *)slotData;
	self.hidden = _data.hidden;
	if (!self.avatarSource)
		self.avatarSource = [[UGTableKit environment] newAvatarSource];
	__weak typeof(self) weakSelf = self;
	self.avatarSource.photoLoaded = ^(int64_t userId) {
		[weakSelf avatarLoaded];
	};
	self.avatarSource.chatPhotoLoaded = ^(int64_t chatId) {
		[weakSelf avatarLoaded];
	};
	_name.text = _data.title;
	_badgeLabel.text = _data.badge;
	UIColor *badgeColour = nil;
	if (_data.badgeTone == UGProfileBadgeToneAccent)
		badgeColour = [[UGTableKit environment] groupedActionColour];
	else if (_data.badgeTone == UGProfileBadgeToneDanger)
		badgeColour = UGColourFromHex(kUGProfileDangerColour);
	_badgeLabel.textColor = badgeColour ?: UGColourFromHex(kUGProfileNameColour);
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
		[[UGTableKit environment] applyStatusDate:_data.statusDate toLabel:_status];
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

- (void)avatarLoaded {
	[self updateAvatarImage:YES];
}

- (BOOL)avatarIsPlaceholder {
	if ([self.avatarSource respondsToSelector:@selector(imageIsPlaceholderForUserId:)] == NO)
		return NO;
	return _data.chat
		? [self.avatarSource imageIsPlaceholderForChatId:_data.chatId]
		: [self.avatarSource imageIsPlaceholderForUserId:_data.userId];
}

- (void)updateAvatarImage:(BOOL)crossfade {
	UIImage *image = _data.chat
		? [self.avatarSource avatarForChatId:_data.chatId name:_data.title]
		: [self.avatarSource avatarForUserId:_data.userId name:_data.title];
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
	BOOL group = _data.variant == UGProfileHeaderVariantGroup;
	CGFloat gap = group ? kUGProfileGroupGap : kUGProfileUserGap;
	CGFloat labelLeft = kUGProfileInset + kUGProfileAvatarSide + gap;
	CGFloat textWidth = width - labelLeft - kUGProfileInset;
	_avatar.frame = CGRectMake(kUGProfileInset, kUGProfileAvatarTop, kUGProfileAvatarSide, kUGProfileAvatarSide);
	_overlay.frame = _avatar.frame;
	_photo.frame = CGRectMake(CGRectGetMaxX(_avatar.frame) - kUGProfilePhotoSide, CGRectGetMaxY(_avatar.frame) - kUGProfilePhotoSide, kUGProfilePhotoSide, kUGProfilePhotoSide);
	_name.frame = CGRectMake(labelLeft, kUGProfileNameTop, textWidth, kUGProfileNameHeight);
	CGFloat badgeX = labelLeft;
	if (_badgeLabel.text.length) {
		CGSize measured = [_name.text sizeWithFont:_name.font];
		CGFloat used = MIN(measured.width, textWidth);
		badgeX = labelLeft + used + kUGProfileBadgeGap;
		CGFloat limit = width - kUGProfileInset * 3;
		if (badgeX > limit)
			badgeX = limit;
	}
	CGSize badgeText = [_badgeLabel.text sizeWithFont:_badgeLabel.font];
	CGFloat badgeWidth = MAX(kUGProfileBadgeLeft, ceil(badgeText.width) + 4);
	CGFloat badgeTop = kUGProfileNameTop + (kUGProfileNameHeight - kUGProfileBadgeSide) / 2;
	_badgeLabel.frame = CGRectMake(badgeX, kUGProfileNameTop, badgeWidth, kUGProfileNameHeight);
	CGRect badgeFrame = CGRectMake(badgeX, badgeTop, kUGProfileBadgeSide, kUGProfileBadgeSide);
	_badgeView.frame = badgeFrame;
	_badgeAnimationView.frame = badgeFrame;
	CGFloat retina = [UIScreen mainScreen].scale > 1.5f ? 0.5f : 0.0f;
	CGFloat statusTop = group ? kUGProfileGroupStatusTop + retina : kUGProfileUserStatusTop;
	CGFloat statusX = group ? labelLeft + 1 : labelLeft;
	_status.frame = CGRectMake(statusX, statusTop, textWidth, kUGProfileStatusHeight);
	_statusHit.frame = _status.frame;
	_detail.frame = CGRectMake(statusX, CGRectGetMaxY(_status.frame) - 4, textWidth, kUGProfileDetailHeight);
}

@end
