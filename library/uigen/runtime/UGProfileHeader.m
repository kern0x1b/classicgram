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
static const unsigned int kUGProfileNameColour = 0x222932;
static const unsigned int kUGProfileStatusColour = 0x6d7d90;
static const unsigned int kUGProfileShadowColour = 0xedf0f5;
static const unsigned int kUGProfileDangerColour = 0xc23c2e;
static const CGFloat kUGProfilePhotoSide = 24;

static BOOL UGProfileSameText(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation UGProfileHeaderData

+ (instancetype)profileHeaderWithVariant:(UGProfileHeaderVariant)variant {
	UGProfileHeaderData *data = [[self alloc] init];
	data->_variant = variant;
	data.height = variant == UGProfileHeaderVariantGroup ? kUGProfileGroupHeight : kUGProfileUserHeight;
	return data;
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
		&& self.hidden == other.hidden && UGProfileSameText(self.title, other.title)
		&& UGProfileSameText(self.badge, other.badge) && UGProfileSameText(self.status, other.status);
}

@end

@implementation UGProfileHeaderCell {
	UGProfileHeaderData *_data;
	UIButton *_avatar;
	UIImageView *_overlay;
	UIButton *_photo;
	UILabel *_name;
	UILabel *_badgeLabel;
	UILabel *_status;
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
		_overlay = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"ProfileAvatarOverlay.png"]];
		_overlay.userInteractionEnabled = NO;
		[self.contentView addSubview:_overlay];
		_photo = [UIButton buttonWithType:UIButtonTypeCustom];
		_photo.exclusiveTouch = YES;
		_photo.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.4f];
		_photo.layer.cornerRadius = kUGProfilePhotoSide / 2;
		_photo.clipsToBounds = YES;
		[_photo addTarget:self action:@selector(photoTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_photo];
		_name = [[UILabel alloc] initWithFrame:CGRectZero];
		_name.font = [UIFont boldSystemFontOfSize:19];
		_name.textColor = UGColourFromHex(kUGProfileNameColour);
		_name.shadowColor = [UGColourFromHex(kUGProfileShadowColour) colorWithAlphaComponent:0.28f];
		_name.shadowOffset = CGSizeMake(0, 1);
		_name.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_name];
		_badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_badgeLabel.font = [UIFont systemFontOfSize:17];
		_badgeLabel.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_badgeLabel];
		_status = [[UILabel alloc] initWithFrame:CGRectZero];
		_status.font = [UIFont systemFontOfSize:14];
		_status.textColor = UGColourFromHex(kUGProfileStatusColour);
		_status.shadowColor = [UGColourFromHex(kUGProfileShadowColour) colorWithAlphaComponent:0.28f];
		_status.shadowOffset = CGSizeMake(0, 1);
		_status.backgroundColor = [UIColor clearColor];
		_status.userInteractionEnabled = YES;
		[self.contentView addSubview:_status];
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
	_status.text = nil;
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
	_badgeLabel.hidden = _data.badge.length == 0;
	UIColor *badgeColour = nil;
	if (_data.badgeTone == UGProfileBadgeToneAccent)
		badgeColour = [[UGTableKit environment] groupedActionColour];
	else if (_data.badgeTone == UGProfileBadgeToneDanger)
		badgeColour = UGColourFromHex(kUGProfileDangerColour);
	_badgeLabel.textColor = badgeColour ?: UGColourFromHex(kUGProfileNameColour);
	_status.text = _data.status;
	_status.hidden = _data.status.length == 0;
	_statusHit.hidden = _data.statusAction == nil;
	_photo.hidden = _data.photoAction == nil;
	_overlay.hidden = _overlay.image == nil;
	[self updateAvatarImage];
	[self setNeedsLayout];
}

- (void)avatarLoaded {
	[self updateAvatarImage];
}

- (void)updateAvatarImage {
	UIImage *image = _data.chat
		? [self.avatarSource avatarForChatId:_data.chatId name:_data.title]
		: [self.avatarSource avatarForUserId:_data.userId name:_data.title];
	[_avatar setImage:image forState:UIControlStateNormal];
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
	if (_data.badge.length) {
		CGSize measured = [_name.text sizeWithFont:_name.font];
		CGFloat used = MIN(measured.width, textWidth);
		badgeX = labelLeft + used + kUGProfileBadgeGap;
		CGFloat limit = width - kUGProfileInset * 3;
		if (badgeX > limit)
			badgeX = limit;
	}
	_badgeLabel.frame = CGRectMake(badgeX, kUGProfileNameTop, kUGProfileBadgeLeft, kUGProfileNameHeight);
	CGFloat retina = [UIScreen mainScreen].scale > 1.5f ? 0.5f : 0.0f;
	CGFloat statusTop = group ? kUGProfileGroupStatusTop + retina : kUGProfileUserStatusTop;
	CGFloat statusX = group ? labelLeft + 1 : labelLeft;
	_status.frame = CGRectMake(statusX, statusTop, textWidth, kUGProfileStatusHeight);
	_statusHit.frame = _status.frame;
}

@end
