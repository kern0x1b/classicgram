#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (ScrollPosition)
- (int64_t)topVisibleMessageIdWithDelta:(CGFloat *)delta;
- (BOOL)placeRow:(NSInteger)row atTopWithDelta:(CGFloat)delta;
- (NSInteger)rowAtOrAfterMessageId:(int64_t)messageId;
- (void)rememberScrollPosition;
- (void)updateShortContentInset;
- (void)scrollToBottomAnimated:(BOOL)animated;
- (void)resolveOpenAnchor;

@end
