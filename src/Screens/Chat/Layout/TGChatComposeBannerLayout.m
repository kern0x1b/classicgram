#import "TGChatComposeBannerLayout.h"
#import "TGMessageLayoutBuilder.h"

const CGFloat TGChatComposeBannerHeight = 28.0f;

static const CGFloat kTGChatComposeBannerTextLeft = 10.0f;
static const CGFloat kTGChatComposeBannerTextTop = 4.0f;
static const CGFloat kTGChatComposeBannerTextHeight = 20.0f;
static const CGFloat kTGChatComposeBannerCancelWidth = 44.0f;
static const CGFloat kTGChatComposeBannerTextRight = kTGChatComposeBannerCancelWidth + 12.0f;

CGRect TGChatComposeBannerFrame(CGFloat barWidth, CGFloat inputBarTop, CGFloat actionBarInset) {
	return CGRectMake(0, inputBarTop - actionBarInset - TGChatComposeBannerHeight,
		barWidth, TGChatComposeBannerHeight);
}

CGRect TGChatComposeBannerLabelFrame(CGFloat barWidth) {
	return CGRectMake(kTGChatComposeBannerTextLeft, kTGChatComposeBannerTextTop,
		barWidth - kTGChatComposeBannerTextRight, kTGChatComposeBannerTextHeight);
}

CGRect TGChatComposeBannerHairlineFrame(CGFloat barWidth) {
	return CGRectMake(0, 0, barWidth, kMessageLayoutRetinaPixel);
}

CGRect TGChatComposeBannerCancelFrame(CGFloat barWidth) {
	return CGRectMake(barWidth - kTGChatComposeBannerCancelWidth, 0,
		kTGChatComposeBannerCancelWidth, TGChatComposeBannerHeight);
}
