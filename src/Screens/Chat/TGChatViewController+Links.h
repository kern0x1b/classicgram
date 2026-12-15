#import "TGChatViewControllerInternal.h"

#import "TGEmojiLabel.h"

@interface TGChatViewController (Links)
- (void)followTextTarget:(NSDictionary *)target anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)openExternalLink:(NSString *)url;
- (void)openLink:(NSString *)url anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)presentOauthMatchCodePickerForUrl:(NSString *)url
									 info:(TDOauthLinkInfo *)info
									codes:(NSArray *)codes;
- (void)confirmExternalLink:(NSString *)url;
- (void)touchedMessageBackground;
- (void)openLinkInMessage:(TGMessagePresentation *)m;
- (TGEmojiLabel *)richBodyLabelForCell:(UITableViewCell *)cell;
- (void)forgetLayoutOfMessage:(NSNumber *)messageId;
- (void)followRichLink:(NSDictionary *)link inRow:(NSInteger)row anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (BOOL)handleRichTapInRow:(NSInteger)row;
- (void)reloadRow:(NSInteger)row;

@end
