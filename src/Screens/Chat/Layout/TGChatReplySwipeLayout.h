#import <UIKit/UIKit.h>

extern const CGFloat TGChatReplySwipeIconSide;

CGRect TGChatReplySwipeIconFrame(void);
CGPoint TGChatReplySwipeArrowCentre(CGRect cellBox, CGFloat arrowInset);
CGFloat TGChatReplySwipeArrowInset(BOOL outgoing);
CGFloat TGChatReplySwipeTrigger(BOOL outgoing);
CGFloat TGChatReplySwipeOffset(CGFloat dragged, CGFloat trigger);
