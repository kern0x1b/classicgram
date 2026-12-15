#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Alerts)
- (void)presentQuoteOutdatedAlertForMessageIds:(NSArray *)messageIds;
- (void)joinChatByInviteLinkRetrying:(NSString *)invite;
- (void)startPendingBotLink:(NSString *)link anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)addBotFromLink:(NSString *)link anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)confirmJoinChatByInviteLink:(NSString *)invite info:(TDChatInviteLinkInfo *)info;
- (NSString *)textInAlert:(UIAlertView *)alertView;
- (void)presentAiSuggestion:(NSString *)suggestion original:(NSString *)original title:(NSString *)title;

- (void)showAlertTitle:(NSString *)title message:(NSString *)message;
- (void)showRecordingFailure;

@end
