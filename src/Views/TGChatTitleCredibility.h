#import <UIKit/UIKit.h>

@class TGPeerBadges;

NSString *TGChatTitleCredibilityMark(TGPeerBadges *badges);

BOOL TGChatTitleCredibilityMarkIsWarning(TGPeerBadges *badges);

CGFloat TGChatTitleCredibilityRoom(CGFloat markWidth);

CGRect TGChatTitleCredibilityFrame(CGFloat titleWidth, CGFloat nameTextWidth, CGSize markSize,
	CGFloat nameTop);
