#import "TGChatViewControllerInternal.h"

@class TGAlertView;

@interface TGChatViewController (Polls)
- (void)handlePollAddOptionAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;
- (void)showPollComposer;
- (void)promptAddPollOptionForRow:(NSInteger)row;
- (void)retractPollVoteForRow:(NSInteger)row;
- (NSString *)pollSubtitleFor:(TGMessagePresentation *)m;

- (void)installPollHandler;

@end
