#import <UIKit/UIKit.h>

extern const CGFloat kChatEmptyPlateWidth;
extern const CGFloat kChatEmptyPlateHeight;
extern const CGFloat kChatEmptyLabelMaxWidth;
extern const CGFloat kChatFloatingButtonSide;
extern const CGFloat kChatFloatingButtonGap;

CGRect TGChatEmptyPlateFrame(CGRect history, CGFloat pinnedBannerInset);
CGRect TGChatEmptyGlyphFrame(CGSize glyphSize);
CGRect TGChatEmptyLabelFrame(CGSize labelSize);
CGFloat TGChatFloatingStackBottom(CGFloat inputBarMinY, CGFloat composeBannerInset, CGFloat actionBarInset);
CGRect TGChatFloatingButtonFrame(CGFloat boundsWidth, CGFloat stackBottom, NSInteger index);
CGRect TGChatScrollDownBadgeFrame(CGFloat textWidth);
