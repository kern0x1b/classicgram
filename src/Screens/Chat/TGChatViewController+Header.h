#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Header)
- (void)videoChatDidChange:(TGChatVideoChatDidChangePayload *)payload;
- (void)muteFromChat:(UIButton *)button;
- (void)layoutTitleView;
- (void)buildTitleView;
- (void)buildBackButton;
- (void)updateBackButtonUnreadBadge;
- (void)unreadCounterRelevantUpdateReceived:(TGNotificationUpdatePayload *)payload;
- (void)buildAvatarButton;

@end
