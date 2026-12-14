#import "AppDelegate.h"
#import "TGAuthState.h"
#import "TGLaunchTiming.h"
#import "TGMemorySampler.h"
@class TDError;
@class TDInternalLinkTypePublicChat;
@class TGNotificationManagerDidRequestOpenChatPayload;

extern const NSInteger kAppLanguagePackAlertTag;
extern const NSInteger kAppJoinLinkAlertTag;
extern const NSInteger kAppBotStartAlertTag;

extern void TGEmojiPurgeImages(void);

@protocol TGTabBarHitTesting <NSObject>
- (int)indexForLocation:(CGPoint)location;
- (int)tabForSlot:(int)slot;
@end

@interface AppDelegate ()

@property (nonatomic, strong) id passcodeUnlockObserverToken;
@property (nonatomic, strong) id notificationManagerOpenChatObserverToken;
@property (nonatomic, strong) id accountWillSwitchObserverToken;
@property (nonatomic, strong) id accountDidSwitchObserverToken;
@property (nonatomic, strong) id authStateObserverToken;
@property (nonatomic, strong) id clientErrorObserverToken;
@property (nonatomic, strong) id floodWaitObserverToken;

@property (nonatomic, assign) BOOL safeMode;
@property (nonatomic, assign) BOOL tdlibStartPending;
@property (nonatomic, assign) BOOL tdlibStartDeferred;
@property (nonatomic, assign) BOOL chatListWillLayOut;
@property (nonatomic, assign) int64_t pendingNotificationChatId;
@property (nonatomic, assign) int64_t pendingNotificationThreadId;

@end

@interface AppDelegate (Private)

- (void)buildWindowAndInitialUI;
- (void)showLoadingUI;
- (void)showAccountSlotErrorUI;
- (void)resetAccountSlotSelection;
- (void)continueLaunchAfterSlotRecovery;
- (void)showDatabaseKeyFailureWithMessage:(NSString *)message;
- (void)databaseKeyRetryTapped;
- (void)databaseKeyBackTapped;
- (void)confirmResetLocalDataWithMessage:(NSString *)msg;
- (void)watchAccountSwitching;
- (void)tearDownUIForAccountSwitch;
- (void)scheduleTDLibStart;
- (void)startTDLibAfterFirstLayout;
- (void)startTDLib;
- (void)openPendingNotificationChat;
- (void)notificationManagerDidRequestOpenChat:(TGNotificationManagerDidRequestOpenChatPayload *)payload;
- (void)installCrossLayerProviders;
- (void)installMusicPlayerBarHooks;
- (void)handleBotStartLinkURL:(NSURL *)url;
- (void)startPendingAppBotLink:(NSString *)link;
- (void)addBotFromLink:(NSString *)link;
- (void)showBotAddFailure:(TDError *)addError;
- (void)handleChatFolderInviteLinkURL:(NSURL *)url;
- (BOOL)handleAppURL:(NSURL *)url;
- (BOOL)handleDebugHarnessURL:(NSURL *)url;
- (void)installHarnessCommandWatcher;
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
- (UINavigationController *)navigationControllerForPush;
- (void)openChatFromNotification:(int64_t)chatId
					focusMessageId:(int64_t)messageId
						  threadId:(int64_t)threadId;
- (void)applyAuthState:(TGAuthState)state;
- (void)adoptSystemLanguagePackIfNeeded;

@end
