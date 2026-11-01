#import "UGGroupedMetrics.h"

static const CGFloat kTitledHeaderHeight = 46.0f;
static const CGFloat kUntitledHeaderHeight = 8.0f;
static const CGFloat kCommentVerticalPadding = 14.0f;

CGFloat UGGroupedHeaderHeight(NSString *title) {
	return [title isKindOfClass:[NSString class]] && title.length > 0
		? kTitledHeaderHeight
		: kUntitledHeaderHeight;
}

CGFloat UGGroupedCommentHeight(CGFloat textHeight) {
	return textHeight <= 0 ? 0 : textHeight + kCommentVerticalPadding;
}

CGFloat UGGroupedFooterHeight(NSString *caption, CGFloat measured) {
	if (!caption.length)
		return 1;
	return measured > 0 ? measured : 1;
}
