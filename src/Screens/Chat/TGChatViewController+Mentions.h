#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Mentions)
- (void)loadUnreadMentions;
- (void)loadUnreadReactions;
- (void)unreadMentionsUpdateReceived:(TGChatUnreadMentionsDidChangePayload *)payload;
- (void)unreadReactionsUpdateReceived:(TGChatUnreadReactionsDidChangePayload *)payload;

@end
