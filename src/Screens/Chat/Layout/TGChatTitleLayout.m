#import "TGChatTitleLayout.h"
#import "TGChatTitleMute.h"
#import "TGChatTitleCredibility.h"
#import "TGChatTitlePremium.h"

const CGFloat TGChatTitleAvatarSide = 35.0f;

static const CGFloat kTGChatTitleDefaultLeftWidth = 54.0f;
static const CGFloat kTGChatTitleDefaultRightWidth = 37.0f;
static const CGFloat kTGChatTitleItemGap = 13.0f;
static const CGFloat kTGChatTitleMinWidth = 80.0f;
static const CGFloat kTGChatTitleHeightWithStatus = 36.0f;
static const CGFloat kTGChatTitleHeightWithoutStatus = 22.0f;
static const CGFloat kTGChatTitleNameHeight = 21.0f;
static const CGFloat kTGChatTitleNameTopWithoutStatus = 1.0f;
static const CGFloat kTGChatTitleStatusHeight = 15.0f;
static const CGFloat kTGChatTitleStatusBottomInset = 3.0f;

CGRect TGChatTitleAvatarFrame(void) {
	return CGRectMake(0, 0, TGChatTitleAvatarSide, TGChatTitleAvatarSide);
}

TGChatTitleFrames TGChatTitleFramesMake(TGChatTitleInputs inputs) {
	CGFloat leftWidth = (inputs.hasLeftView ? inputs.leftViewWidth : kTGChatTitleDefaultLeftWidth) + kTGChatTitleItemGap;
	CGFloat rightWidth = (inputs.hasRightView ? inputs.rightViewWidth : kTGChatTitleDefaultRightWidth) + kTGChatTitleItemGap;
	CGFloat maxWidth = inputs.screenWidth - 2 * MAX(leftWidth, rightWidth);
	if (maxWidth < kTGChatTitleMinWidth)
		maxWidth = kTGChatTitleMinWidth;

	CGFloat statusWidth = inputs.hasStatus ? inputs.statusWidth : 0.0f;
	CGFloat width = ceil(MAX(inputs.nameWidth, statusWidth));
	if (width > maxWidth)
		width = maxWidth;
	if (((int)width) % 2 != 0)
		width += 1;

	CGFloat height = inputs.hasStatus ? kTGChatTitleHeightWithStatus : kTGChatTitleHeightWithoutStatus;
	const CGFloat retinaPixel = ([UIScreen mainScreen].scale > 1.0f) ? 0.5f : 0.0f;

	CGSize markSize = inputs.hasMark ? CGSizeMake(ceil(inputs.markSize.width), ceil(inputs.markSize.height)) : CGSizeZero;
	CGFloat markRoom = TGChatTitleCredibilityRoom(markSize.width);
	CGSize premiumSize = inputs.hasPremium ? inputs.premiumSize : CGSizeZero;
	CGFloat premiumRoom = inputs.hasPremium ? TGChatTitlePremiumRoom(premiumSize.width) : 0.0f;
	CGSize muteSize = inputs.muteSize;
	CGFloat muteRoom = inputs.muted ? muteSize.width + kTGChatTitleMuteIconGap : 0.0f;
	if (inputs.muted || markRoom > 0.0f || premiumRoom > 0.0f)
		width = TGChatTitleWidthWithMuteIcon(width, muteSize.width * (inputs.muted ? 1.0f : 0.0f) + markRoom + premiumRoom, maxWidth);

	CGFloat nameY = inputs.hasStatus ? 0 : kTGChatTitleNameTopWithoutStatus;
	CGFloat nameTextWidth = ceil(inputs.nameWidth);

	TGChatTitleFrames frames;
	frames.header = CGRectMake(0, 0, width + muteRoom + markRoom + premiumRoom, height);
	frames.name = CGRectMake(0, nameY, width, kTGChatTitleNameHeight);
	frames.status = CGRectMake(0, height - kTGChatTitleStatusHeight - kTGChatTitleStatusBottomInset + retinaPixel,
		width, kTGChatTitleStatusHeight);
	frames.mark = inputs.hasMark ? TGChatTitleCredibilityFrame(width, nameTextWidth, markSize, nameY) : CGRectZero;
	frames.premium = inputs.hasPremium
		? TGChatTitlePremiumFrame(width, nameTextWidth + markRoom, premiumSize, nameY)
		: CGRectZero;
	frames.mute = inputs.muted
		? TGChatTitleMuteIconFrame(width, nameTextWidth + markRoom + premiumRoom, muteSize, nameY)
		: CGRectZero;
	return frames;
}
