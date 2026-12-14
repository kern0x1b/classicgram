#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (OAuth)
- (void)presentOauthLoginForUrl:(NSString *)url;
- (void)declineOauthRequestForUrl:(NSString *)url;
- (void)presentOauthConfirmForUrl:(NSString *)url info:(TDOauthLinkInfo *)info matchCode:(NSString *)matchCode;

@end
