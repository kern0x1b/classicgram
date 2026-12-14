#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (TapReactions)
- (NSString *)originalTextOf:(TGMessagePresentation *)m;
- (NSArray *)originalEntitiesOf:(TGMessagePresentation *)m;
- (BOOL)messageHasQuotableText:(TGMessagePresentation *)m;
- (void)showActionsForRow:(NSInteger)row;
- (void)messageDoubleTapped:(UITapGestureRecognizer *)tap;
- (void)setPressedRow:(NSInteger)row;
- (void)showActionsSheetForRow:(NSInteger)row;
- (NSString *)textOf:(TGMessagePresentation *)m;
- (void)showReactionPickerForMessage:(int64_t)messageId fromView:(UIView *)source;
- (NSString *)savableMediaKindFor:(TGMessagePresentation *)m;
- (TGRichTextLayout *)textSelectionLayoutFor:(TGMessagePresentation *)m text:(NSString *)text item:(TGMessageItem *)item;
- (void)beginTextSelectionForMessage:(TGMessagePresentation *)m;
- (void)endTextSelection;
- (void)repaintBubbleArtworkOnRow:(NSInteger)row;
- (void)sendQuickReactionToMessage:(int64_t)messageId;

@end
