#import "TGChatPinnedBannerLayout.h"

const CGFloat TGChatPinnedBannerHeight = 39.0f;

static const CGFloat kTGChatPinnedTextLeft = 12.0f;
static const CGFloat kTGChatPinnedCloseWidth = 32.0f;
static const CGFloat kTGChatPinnedTextRight = kTGChatPinnedCloseWidth + 4.0f;
static const CGFloat kTGChatPinnedCaptionTop = 3.0f;
static const CGFloat kTGChatPinnedCaptionHeight = 16.0f;
static const CGFloat kTGChatPinnedBodyTop = 19.0f;
static const CGFloat kTGChatPinnedBodyHeight = 17.0f;
static const CGFloat kTGChatPinnedHairlineHeight = 1.0f;

static CGFloat TGChatPinnedTextWidth(CGFloat barWidth) {
	return barWidth - kTGChatPinnedTextLeft - kTGChatPinnedTextRight;
}

CGRect TGChatPinnedBannerFrame(CGFloat barWidth) {
	return CGRectMake(0, 0, barWidth, TGChatPinnedBannerHeight);
}

CGRect TGChatPinnedBannerCaptionFrame(CGFloat barWidth) {
	return CGRectMake(kTGChatPinnedTextLeft, kTGChatPinnedCaptionTop,
		TGChatPinnedTextWidth(barWidth), kTGChatPinnedCaptionHeight);
}

CGRect TGChatPinnedBannerBodyFrame(CGFloat barWidth) {
	return CGRectMake(kTGChatPinnedTextLeft, kTGChatPinnedBodyTop,
		TGChatPinnedTextWidth(barWidth), kTGChatPinnedBodyHeight);
}

CGRect TGChatPinnedBannerCloseFrame(CGFloat barWidth) {
	return CGRectMake(barWidth - kTGChatPinnedCloseWidth, 0, kTGChatPinnedCloseWidth,
		TGChatPinnedBannerHeight - kTGChatPinnedHairlineHeight);
}

CGRect TGChatPinnedBannerHairlineFrame(CGFloat barWidth) {
	return CGRectMake(0, TGChatPinnedBannerHeight - kTGChatPinnedHairlineHeight, barWidth,
		kTGChatPinnedHairlineHeight);
}

CGRect TGChatPinnedBannerHighlightFrame(CGFloat barWidth) {
	return CGRectMake(0, 0, barWidth, TGChatPinnedBannerHeight - kTGChatPinnedHairlineHeight);
}
