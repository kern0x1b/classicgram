#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Links)
- (void)followTextTarget:(NSDictionary *)target;
- (void)openExternalLink:(NSString *)url;
- (void)presentOauthMatchCodePickerForUrl:(NSString *)url
									 info:(TDOauthLinkInfo *)info
									codes:(NSArray *)codes;
- (void)confirmExternalLink:(NSString *)url;
- (void)touchedMessageBackground;
- (void)openLink:(NSString *)url;
- (void)openLinkInMessage:(TGMessagePresentation *)m;
- (TGEmojiLabel *)richBodyLabelForCell:(UITableViewCell *)cell;
- (void)forgetLayoutOfMessage:(NSNumber *)messageId;
- (void)followRichLink:(NSDictionary *)link inRow:(NSInteger)row;
- (BOOL)handleRichTapInRow:(NSInteger)row;
- (void)reloadRow:(NSInteger)row;

@end
