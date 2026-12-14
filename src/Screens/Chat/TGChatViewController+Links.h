#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Links)
- (void)followTextTarget:(NSDictionary *)target anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)openExternalLink:(NSString *)url;
- (void)openLink:(NSString *)url anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)openLinkInMessage:(TGMessagePresentation *)m;
- (TGEmojiLabel *)richBodyLabelForCell:(UITableViewCell *)cell;
- (void)forgetLayoutOfMessage:(NSNumber *)messageId;
- (void)followRichLink:(NSDictionary *)link inRow:(NSInteger)row anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (BOOL)handleRichTapInRow:(NSInteger)row;
- (void)reloadRow:(NSInteger)row;
- (void)presentOauthMatchCodePickerForUrl:(NSString *)url
									 info:(TDOauthLinkInfo *)info
									codes:(NSArray *)codes;
- (void)confirmExternalLink:(NSString *)url;
- (void)touchedMessageBackground;

@end
