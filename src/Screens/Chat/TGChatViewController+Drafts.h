#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Drafts)
- (void)refreshSendAsPlaceholder;
- (void)showSelfDestructTimerPicker;
- (void)runSendAsPickerIndex:(NSInteger)index;
- (void)runSendOption:(TGChatSendOption)option;
- (void)restoreDraft;
- (void)flushDraftOnAppState;
- (void)saveDraft;
- (void)chatDraftChanged:(TGChatDraftDidChangePayload *)payload;
- (void)sendHeld:(UILongPressGestureRecognizer *)hold;
- (void)loadAvailableSenders;
- (void)chatMessageSenderChanged:(TGChatMessageSenderDidChangePayload *)payload;
- (BOOL)isRemindersChat;
- (BOOL)allowsViewOnceMedia;

@end
