#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Links)
- (void)followTextTarget:(NSDictionary *)target anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)openExternalLink:(NSString *)url;
- (BOOL)openMediaTimestamp:(NSTimeInterval)seconds forRow:(NSInteger)row;
- (void)openLink:(NSString *)url anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (void)openLinkInMessage:(TGMessagePresentation *)m;
- (TGEmojiLabel *)richBodyLabelForCell:(UITableViewCell *)cell;
- (void)forgetLayoutOfMessage:(NSNumber *)messageId;
- (void)followRichLink:(NSDictionary *)link inRow:(NSInteger)row anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView;
- (BOOL)handleRichTapInRow:(NSInteger)row;
- (void)reloadRow:(NSInteger)row;
- (void)resolveAndOpenLink:(NSString *)url;
- (BOOL)routeInternalLink:(TDInternalLinkType *)link originalUrl:(NSString *)originalUrl;
- (BOOL)routeSettingsLink:(TDSettingsSection *)section;
- (void)presentOauthLoginForUrl:(NSString *)url;
- (void)presentOauthMatchCodePickerForUrl:(NSString *)url
									 info:(TDOauthLinkInfo *)info
									codes:(NSArray *)codes;
- (void)presentOauthConfirmForUrl:(NSString *)url info:(TDOauthLinkInfo *)info matchCode:(NSString *)matchCode;
- (void)explainUnsupportedLink:(NSString *)url;
- (void)openChatId:(int64_t)targetChatId title:(NSString *)title isGroup:(BOOL)isGroup;
- (void)openChatId:(int64_t)targetChatId
			 title:(NSString *)title
		   isGroup:(BOOL)isGroup
	  focusMessage:(int64_t)messageId;
- (void)openChatId:(int64_t)targetChatId
			 title:(NSString *)title
		   isGroup:(BOOL)isGroup
	  focusMessage:(int64_t)messageId
		completion:(void (^)(TGChatViewController *chat))completion;
- (void)confirmExternalLink:(NSString *)url;
- (void)openInstantView:(NSString *)url;
- (void)openInstantView:(NSString *)url fallbackURL:(NSString *)fallbackURL;
- (void)pushRichMessageReaderWithBlocks:(NSArray *)blocks title:(NSString *)title;
- (void)openRichMessage:(TGMessagePresentation *)m;
- (NSTimeInterval)mediaTimestampInMessage:(TGMessagePresentation *)m;
- (void)touchedMessageBackground;

@end
