#import "TGChatTitleCredibility.h"

#import "TGLocalization.h"
#import "TGStrings.h"

static const CGFloat kMarkTopOffset = 3.0f;
static const CGFloat kCredibilityGap = 4.0f;

static BOOL TGChatTitleBool(id value) {
	return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

NSString *TGChatTitleCredibilityMark(NSDictionary *badges) {
	if (![badges isKindOfClass:NSDictionary.class])
		return nil;
	if (TGChatTitleBool(badges[@"isScam"]))
		return [TGStr_Message_ScamAccount() uppercaseString];
	if (TGChatTitleBool(badges[@"isFake"]))
		return [TGStr_Message_FakeAccount() uppercaseString];
	if (TGChatTitleBool(badges[@"isVerified"]))
		return @"✓";
	return nil;
}

BOOL TGChatTitleCredibilityMarkIsWarning(NSDictionary *badges) {
	if (![badges isKindOfClass:NSDictionary.class])
		return NO;
	return TGChatTitleBool(badges[@"isScam"]) || TGChatTitleBool(badges[@"isFake"]);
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
