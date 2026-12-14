#import "AppDelegate.h"
#import "TGAppCoordinator.h"
#import "TGAuthState.h"
#import "TGLaunchTiming.h"
#import "TGMemorySampler.h"
#import "TGTDLibStarter.h"

extern void TGEmojiPurgeImages(void);

@protocol TGTabBarHitTesting <NSObject>
- (int)indexForLocation:(CGPoint)location;
- (int)tabForSlot:(int)slot;
@end

@interface AppDelegate ()

@property (nonatomic, strong) TGTDLibStarter *tdlibStarter;

@end

@interface AppDelegate (Private)

- (void)buildWindowAndInitialUI;
- (BOOL)handleDebugHarnessURL:(NSURL *)url;
- (BOOL)handleTelegramLinkURL:(NSURL *)url host:(NSString *)host;
- (void)resolveAndHandleTelegramLinkURL:(NSURL *)url;
- (void)openPublicChatLinkWithInfo:(TDInternalLinkTypePublicChat *)info;
- (void)openMessageLinkURL:(NSString *)link;
- (void)openChatInviteLinkURL:(NSString *)link;
- (void)joinChatByInviteLinkURL:(NSString *)link;
- (void)openUserTokenLinkURL:(NSString *)token;
- (void)resolveAndHandleStickerSetLinkURL:(NSURL *)url;
- (void)openStickerSetLinkWithName:(NSString *)name;
- (void)resolveAndHandleProxyLinkURL:(NSURL *)url;
- (void)resolveAndHandleLanguagePackLinkURL:(NSURL *)url;
- (void)handleLanguagePackAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex;
- (void)handleJoinLinkAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex;
- (void)showLinkCouldNotBeOpenedToast;
- (UIViewController *)topControllerOnScreen;
- (UIViewController *)presentedControllerOnScreen;
- (UITabBarController *)tabControllerForHarness;
- (UITableView *)firstTableViewIn:(UIView *)root;
- (UIScrollView *)deepestScrollViewIn:(UIView *)root;
- (UIView *)firstResponderUnder:(UIView *)view;
- (UISearchBar *)searchBarUnder:(UIView *)view;
- (void)fireGestureRecognizer:(UIGestureRecognizer *)recognizer;

@end
