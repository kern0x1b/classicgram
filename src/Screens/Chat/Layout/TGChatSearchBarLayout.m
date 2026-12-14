#import "TGChatSearchBarLayout.h"

const CGFloat TGChatSearchBarHeight = 44.0f;
const CGFloat TGChatSearchNavHeight = 32.0f;

static const CGFloat kTGChatSearchHairlineHeight = 1.0f;

static const CGFloat kTGChatSearchNavButtonWidth = 40.0f;
static const CGFloat kTGChatSearchNavInset = 4.0f;
static const CGFloat kTGChatSearchNavCountGap = 8.0f;
static const CGFloat kTGChatSearchNavCountRightInset = 12.0f;

static CGFloat TGChatSearchCountLeft(void) {
	return kTGChatSearchNavInset + kTGChatSearchNavButtonWidth * 2 + kTGChatSearchNavCountGap;
}

CGRect TGChatSearchBarFrame(CGFloat barWidth) {
	return CGRectMake(0, 0, barWidth, TGChatSearchBarHeight);
}

CGRect TGChatSearchNavFrame(CGFloat barWidth, CGFloat top) {
	return CGRectMake(0, top, barWidth, TGChatSearchNavHeight);
}

CGRect TGChatSearchOlderFrame(void) {
	return CGRectMake(kTGChatSearchNavInset, 0, kTGChatSearchNavButtonWidth, TGChatSearchNavHeight);
}

CGRect TGChatSearchNewerFrame(void) {
	return CGRectMake(kTGChatSearchNavInset + kTGChatSearchNavButtonWidth, 0,
		kTGChatSearchNavButtonWidth, TGChatSearchNavHeight);
}

CGRect TGChatSearchCountFrame(CGFloat barWidth) {
	CGFloat left = TGChatSearchCountLeft();
	return CGRectMake(left, 0, barWidth - left - kTGChatSearchNavCountRightInset, TGChatSearchNavHeight);
}

CGRect TGChatSearchNavHairlineFrame(CGFloat barWidth) {
	return CGRectMake(0, TGChatSearchNavHeight - kTGChatSearchHairlineHeight, barWidth, kTGChatSearchHairlineHeight);
}
