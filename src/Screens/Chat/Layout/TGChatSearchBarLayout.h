#import <UIKit/UIKit.h>

extern const CGFloat TGChatSearchBarHeight;
extern const CGFloat TGChatSearchNavHeight;

CGRect TGChatSearchBarFrame(CGFloat barWidth);
CGRect TGChatSearchNavFrame(CGFloat barWidth, CGFloat top);
CGRect TGChatSearchOlderFrame(void);
CGRect TGChatSearchNewerFrame(void);
CGRect TGChatSearchCountFrame(CGFloat barWidth);
CGRect TGChatSearchNavHairlineFrame(CGFloat barWidth);
