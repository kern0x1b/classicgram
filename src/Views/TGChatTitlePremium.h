#import <UIKit/UIKit.h>

@class TGPeerBadges;

extern const CGFloat kTGChatTitlePremiumSide;

UIImage *TGChatTitlePremiumImage(void);

BOOL TGChatTitleShowsPremium(TGPeerBadges *badges);

CGFloat TGChatTitlePremiumRoom(CGFloat iconWidth);

CGRect TGChatTitlePremiumFrame(CGFloat titleWidth, CGFloat precedingWidth, CGSize iconSize,
	CGFloat nameTop);
