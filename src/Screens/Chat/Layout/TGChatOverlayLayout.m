#import "TGChatOverlayLayout.h"

const CGFloat kChatEmptyPlateWidth = 122.0f;
const CGFloat kChatEmptyPlateHeight = 116.0f;
const CGFloat kChatEmptyLabelMaxWidth = 110.0f;
const CGFloat kChatFloatingButtonSide = 36.0f;
const CGFloat kChatFloatingButtonGap = 7.0f;

static const CGFloat kChatEmptyGlyphTop = 23.0f;
static const CGFloat kChatEmptyLabelBottomInset = 8.0f;
static const CGFloat kChatScrollBadgeHeight = 18.0f;
static const CGFloat kChatScrollBadgeMinWidth = 18.0f;
static const CGFloat kChatScrollBadgeTextPadding = 10.0f;
static const CGFloat kChatScrollBadgeTop = -6.0f;

CGRect TGChatEmptyPlateFrame(CGRect history, CGFloat pinnedBannerInset) {
	return CGRectMake(
		floor((history.size.width - kChatEmptyPlateWidth) / 2),
		CGRectGetMinY(history) + pinnedBannerInset +
			floor((history.size.height - pinnedBannerInset - kChatEmptyPlateHeight) / 2),
		kChatEmptyPlateWidth, kChatEmptyPlateHeight);
}

CGRect TGChatEmptyGlyphFrame(CGSize glyphSize) {
	return CGRectMake(floor((kChatEmptyPlateWidth - glyphSize.width) / 2), kChatEmptyGlyphTop,
		glyphSize.width, glyphSize.height);
}

CGRect TGChatEmptyLabelFrame(CGSize labelSize) {
	return CGRectMake(floor((kChatEmptyPlateWidth - labelSize.width) / 2),
		kChatEmptyPlateHeight - labelSize.height - kChatEmptyLabelBottomInset,
		labelSize.width, labelSize.height);
}

CGFloat TGChatFloatingStackBottom(CGFloat inputBarMinY, CGFloat composeBannerInset, CGFloat actionBarInset) {
	return inputBarMinY - composeBannerInset - actionBarInset - kChatFloatingButtonGap;
}

CGRect TGChatFloatingButtonFrame(CGFloat boundsWidth, CGFloat stackBottom, NSInteger index) {
	CGFloat right = boundsWidth - kChatFloatingButtonSide - kChatFloatingButtonGap;
	CGFloat bottom = stackBottom - (index + 1) * kChatFloatingButtonSide - index * kChatFloatingButtonGap;
	return CGRectMake(right, bottom, kChatFloatingButtonSide, kChatFloatingButtonSide);
}

CGRect TGChatScrollDownBadgeFrame(CGFloat textWidth) {
	CGFloat width = MAX(kChatScrollBadgeMinWidth, ceil(textWidth) + kChatScrollBadgeTextPadding);
	return CGRectMake((kChatFloatingButtonSide - width) / 2, kChatScrollBadgeTop, width, kChatScrollBadgeHeight);
}
