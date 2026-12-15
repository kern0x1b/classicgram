#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (SplitLayout)
- (void)outgoingReadStateChanged:(TGChatReadOutboxDidChangePayload *)payload;
- (void)isTranslatableChanged:(TGChatIsTranslatableDidChangePayload *)payload;
- (void)pinnedMessagesChanged:(TGChatPinnedMessagesDidChangePayload *)payload;

@end
