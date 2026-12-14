#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Gestures)
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other;
- (void)runPeerMenuOption:(NSString *)chosen;
- (void)attachReplySwipeToRowCell:(UITableViewCell<TGReplySwipeCell> *)cell;
- (void)inputBarSwiped:(UIPanGestureRecognizer *)pan;
- (void)messageBackgroundTapped:(UITapGestureRecognizer *)tap;
- (void)resetReplySwipeOnCell:(UITableViewCell<TGReplySwipeCell> *)cell;
- (void)showPeerMenuForUserId:(int64_t)userId fromView:(UIView *)view;
- (void)attachPeerGesturesToRowCell:(TGMessageRowCell *)cell;
- (void)refreshPeerGesturesInCell:(TGMessageRowCell *)cell;
- (void)insertMentionOfUser:(int64_t)userId name:(NSString *)name;
- (NSString *)publicUsernameIn:(TDUser *)user;
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer;
- (BOOL)hasDismissableInput;
- (BOOL)canReplyToRow:(NSInteger)row;
- (BOOL)canBeginReplySwipeOnCell:(UITableViewCell<TGReplySwipeCell> *)cell;
- (void)stopReplySwipeAnimationsInCell:(UITableViewCell<TGReplySwipeCell> *)cell;
- (void)applyReplySwipeOffset:(CGFloat)offset toCell:(UITableViewCell<TGReplySwipeCell> *)cell;
- (CGFloat)replySwipeTriggerForRow:(NSInteger)row;
- (CGFloat)replySwipeArrowInsetForRow:(NSInteger)row;
- (void)placeReplyArrowInCell:(UITableViewCell<TGReplySwipeCell> *)cell forRow:(NSInteger)row;
- (void)updateReplyArrowInCell:(UITableViewCell<TGReplySwipeCell> *)cell progress:(CGFloat)progress;
- (void)popReplyArrowInCell:(UITableViewCell<TGReplySwipeCell> *)cell;
- (void)springReplySwipeBackInCell:(UITableViewCell<TGReplySwipeCell> *)cell from:(CGFloat)offset;
- (void)replySwiped:(TGReplySwipeRecognizer *)pan;
- (void)beginReplyToRow:(NSInteger)row;
- (UIView *)bubbleViewForMessageId:(int64_t)messageId;

@end
