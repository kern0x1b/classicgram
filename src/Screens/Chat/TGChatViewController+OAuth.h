#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (OAuth)
- (void)presentOauthLoginForUrl:(NSString *)url;
- (void)presentOauthConfirmForUrl:(NSString *)url info:(TDOauthLinkInfo *)info matchCode:(NSString *)matchCode;
- (void)declineOauthRequestForUrl:(NSString *)url;

@end
