#import <UIKit/UIKit.h>

extern const CGFloat TGChatActionBarHeight;

CGRect TGChatActionBarFrame(CGFloat barWidth, CGFloat inputTop);
CGRect TGChatActionBarHairlineFrame(CGFloat barWidth);
CGRect TGChatActionBarCloseFrame(CGFloat barWidth);
CGRect TGChatActionBarButtonFrame(CGFloat barWidth, NSInteger count, NSInteger index);
CGRect TGChatActionBarDividerFrame(CGFloat barWidth, NSInteger count, NSInteger index);
