#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Polls)
- (void)handlePollAddOptionAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex;
- (void)showPollComposer;
- (void)promptAddPollOptionForRow:(NSInteger)row;
- (void)retractPollVoteForRow:(NSInteger)row;
- (NSString *)pollSubtitleFor:(TGMessagePresentation *)m;

- (void)installPollHandler;

@end
