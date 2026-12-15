#import "TGChatActionBarLayout.h"
#import "TGMessageLayoutBuilder.h"

const CGFloat TGChatActionBarHeight = 40.0f;

static const CGFloat kTGChatActionBarCloseWidth = 36.0f;
static const CGFloat kTGChatActionBarDividerInset = 9.0f;

static CGFloat TGChatActionBarButtonWidth(CGFloat barWidth, NSInteger count) {
	return floor((barWidth - kTGChatActionBarCloseWidth) / count);
}

CGRect TGChatActionBarFrame(CGFloat barWidth, CGFloat inputTop) {
	return CGRectMake(0, inputTop - TGChatActionBarHeight, barWidth, TGChatActionBarHeight);
}

CGRect TGChatActionBarHairlineFrame(CGFloat barWidth) {
	return CGRectMake(0, 0, barWidth, kMessageLayoutRetinaPixel);
}

CGRect TGChatActionBarCloseFrame(CGFloat barWidth) {
	return CGRectMake(barWidth - kTGChatActionBarCloseWidth, 0, kTGChatActionBarCloseWidth, TGChatActionBarHeight);
}

CGRect TGChatActionBarButtonFrame(CGFloat barWidth, NSInteger count, NSInteger index) {
	CGFloat buttonWidth = TGChatActionBarButtonWidth(barWidth, count);
	return CGRectMake(index * buttonWidth, 0, buttonWidth, TGChatActionBarHeight);
}

CGRect TGChatActionBarDividerFrame(CGFloat barWidth, NSInteger count, NSInteger index) {
	CGFloat buttonWidth = TGChatActionBarButtonWidth(barWidth, count);
	return CGRectMake(index * buttonWidth, kTGChatActionBarDividerInset,
		kMessageLayoutRetinaPixel, TGChatActionBarHeight - 2 * kTGChatActionBarDividerInset);
}
