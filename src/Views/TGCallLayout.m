#import "TGCallLayout.h"

static const CGFloat kAvatarSide = 90.0f;
static const CGFloat kAvatarTopRatio = 0.16f;
static const CGFloat kSidePadding = 9.0f;
static const CGFloat kNameGap = 18.0f;
static const CGFloat kNameHeight = 24.0f;
static const CGFloat kStatusGap = 4.0f;
static const CGFloat kStatusHeight = 24.0f;
static const CGFloat kEmojiKeyGap = 2.0f;
static const CGFloat kEmojiKeyHeight = 28.0f;
static const CGFloat kVideoNoticeHeight = 32.0f;
static const CGFloat kPreviewSide = 96.0f;
static const CGFloat kPreviewWidthRatio = 0.75f;
static const CGFloat kPreviewTop = 36.0f;
static const CGFloat kBottomInset = 20.0f;
static const CGFloat kButtonHeight = 43.0f;
static const CGFloat kButtonLift = 45.0f;
static const CGFloat kButtonGap = 10.0f;
static const CGFloat kRatingNameTop = 26.0f;
static const CGFloat kRatingStatusGap = 2.0f;
static const CGFloat kRatingPanelGap = 12.0f;
static const CGFloat kKeyboardHeight = 216.0f;

@implementation TGCallLayout

+ (instancetype)layoutForBounds:(CGRect)bounds retinaPixel:(CGFloat)retinaPixel {
	return [[self alloc] initWithBounds:bounds retinaPixel:retinaPixel];
}

- (instancetype)initWithBounds:(CGRect)bounds retinaPixel:(CGFloat)retinaPixel {
	self = [super init];
	if (self == nil)
		return nil;

	CGFloat width = bounds.size.width;
	CGFloat height = bounds.size.height;
	CGFloat textWidth = width - kSidePadding * 2;

	_avatarSide = kAvatarSide;
	CGFloat avatarY = (CGFloat)(int)(height * kAvatarTopRatio);
	_avatarFrame = CGRectMake((CGFloat)(int)((width - _avatarSide) / 2), avatarY, _avatarSide, _avatarSide);

	_nameFrame = CGRectMake(kSidePadding, avatarY + _avatarSide + kNameGap + retinaPixel, textWidth, kNameHeight);
	_statusFrame = CGRectMake(kSidePadding, CGRectGetMaxY(_nameFrame) + kStatusGap, textWidth, kStatusHeight);
	_emojiKeyFrame = CGRectMake(kSidePadding, CGRectGetMaxY(_statusFrame) + kEmojiKeyGap, textWidth, kEmojiKeyHeight);
	_videoNoticeFrame = CGRectMake(kSidePadding, CGRectGetMaxY(_statusFrame) + kEmojiKeyGap, textWidth, kVideoNoticeHeight);
	_localPreviewFrame = CGRectMake(width - kSidePadding - kPreviewSide * kPreviewWidthRatio, kPreviewTop,
		kPreviewSide * kPreviewWidthRatio, kPreviewSide);

	CGFloat buttonWidth = (CGFloat)(int)((textWidth - kButtonGap) / 2);
	CGFloat baseline = height - kBottomInset;
	_leftFrame = CGRectMake(kSidePadding, baseline - kButtonHeight, buttonWidth, kButtonHeight);
	_rightFrame = CGRectMake(width - kSidePadding - buttonWidth, baseline - kButtonLift, buttonWidth, kButtonLift);
	_speakerFrame = CGRectMake(kSidePadding, baseline - kButtonHeight - kButtonLift, textWidth, kButtonHeight);
	_videoRowFrame = CGRectMake(kSidePadding, baseline - kButtonHeight - kButtonLift - kButtonLift, textWidth, kButtonHeight);
	_videoToggleFrame = CGRectMake(_videoRowFrame.origin.x, _videoRowFrame.origin.y,
		buttonWidth, _videoRowFrame.size.height);
	_cameraSwitchFrame = CGRectMake(CGRectGetMaxX(_videoRowFrame) - buttonWidth,
		_videoRowFrame.origin.y, buttonWidth, _videoRowFrame.size.height);

	_ratingNameFrame = CGRectMake(_nameFrame.origin.x, kRatingNameTop, _nameFrame.size.width, _nameFrame.size.height);
	_ratingStatusFrame = CGRectMake(_statusFrame.origin.x, CGRectGetMaxY(_ratingNameFrame) + kRatingStatusGap,
		_statusFrame.size.width, _statusFrame.size.height);
	CGFloat panelTop = CGRectGetMaxY(_ratingStatusFrame) + kRatingPanelGap;
	_ratingPanelFrame = CGRectMake(0, panelTop, width, height - panelTop);
	_keyboardHeight = kKeyboardHeight;

	return self;
}

@end
