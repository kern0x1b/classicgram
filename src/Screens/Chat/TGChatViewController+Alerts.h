#import "TGChatViewControllerInternal.h"

@class TGAlertView;

@interface TGChatViewController (Alerts)
- (void)handleAllowBotAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
- (void)handleBotPasswordAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
- (void)handleBotRequestLocationAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
- (void)handleBotRequestPhoneAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
- (void)handleVenueTitleAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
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
