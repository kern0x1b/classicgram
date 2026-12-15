#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (ChatActionBar)
- (BOOL)postingBlocked;
- (BOOL)blockSendForSlowMode;
- (void)recomputeComposerState;
- (void)applyPostingRights;
- (void)composerPermissionsChanged:(TGChatPermissionsDidChangePayload *)payload;
- (void)frozenAccountStateChanged;
- (void)chatMemberChanged:(TGChatMemberDidChangePayload *)payload;
- (void)chatMuteStateChanged:(TGChatNotificationSettingsDidChangePayload *)payload;
- (void)secretChatStateNotificationReceived:(TGSecretChatStateDidChangePayload *)payload;
- (void)chatActionBarChanged:(TGChatActionBarDidChangePayload *)payload;
- (void)removeChannelActionBar;
- (void)buildChannelActionBar;
- (void)updateChannelActionTitle;
- (void)refreshSecretChatBlockedStatusText;
- (void)unblockFromChat:(UIButton *)button;
- (void)openFrozenAccountDetails:(UIButton *)button;
- (void)runActionBarBlockOption:(NSString *)title;
- (void)loadChatActionBar;
- (void)performActionBarReportSpam;
- (void)performActionBarSharePhoneNumber;

@end
