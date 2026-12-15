#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (ScrollPosition)
- (int64_t)topVisibleMessageIdWithDelta:(CGFloat *)delta;
- (BOOL)placeRow:(NSInteger)row atTopWithDelta:(CGFloat)delta;
- (NSInteger)rowAtOrAfterMessageId:(int64_t)messageId;
- (void)rememberScrollPosition;
- (void)updateShortContentInset;
- (void)scrollToBottomAnimated:(BOOL)animated;
- (void)resolveOpenAnchor;
- (void)hideHistorySpinner;
- (void)showHistorySpinnerAfterGrace;
- (BOOL)historyStraddlesOpenAnchor:(NSArray *)messages;
- (void)readWhatIsOnScreenSoon;
- (void)settleScrollFinal:(BOOL)final keepingTop:(int64_t)keepId delta:(CGFloat)keepDelta atBottom:(BOOL)wasAtBottom;

@end
