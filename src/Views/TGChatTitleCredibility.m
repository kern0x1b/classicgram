#import "TGChatTitleCredibility.h"

#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGUserStatusDerivation.h"

static const CGFloat kMarkTopOffset = 3.0f;
static const CGFloat kCredibilityGap = 4.0f;

NSString *TGChatTitleCredibilityMark(TGPeerBadges *badges) {
	if (badges.isScam)
		return [TGStr_Message_ScamAccount() uppercaseString];
	if (badges.isFake)
		return [TGStr_Message_FakeAccount() uppercaseString];
	if (badges.isVerified)
		return @"✓";
	return nil;
}

BOOL TGChatTitleCredibilityMarkIsWarning(TGPeerBadges *badges) {
	return badges.isScam || badges.isFake;
}

CGFloat TGChatTitleCredibilityRoom(CGFloat markWidth) {
	if (markWidth <= 0.0f)
		return 0.0f;
	return markWidth + kCredibilityGap;
}

CGRect TGChatTitleCredibilityFrame(CGFloat titleWidth, CGFloat nameTextWidth, CGSize markSize,
	CGFloat nameTop) {
	CGFloat textWidth = MIN(titleWidth, nameTextWidth);
	CGFloat left = (titleWidth - textWidth) / 2 + textWidth + kCredibilityGap;
	return CGRectMake(left, nameTop + kMarkTopOffset, markSize.width, markSize.height);
}
