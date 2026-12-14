#import <UIKit/UIKit.h>
#import "TGCoordinator.h"

@interface TGAppCoordinator : TGCoordinator

- (instancetype)initWithWindow:(UIWindow *)window;
- (void)observeAppEvents;
- (void)applicationDidFinishLaunching;
- (void)applicationWillResignActive;
- (void)applicationDidEnterBackground;
- (void)applicationWillEnterForeground;
- (void)applicationDidBecomeActive;

@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UIViewController *rootViewController;
@property (nonatomic, copy) NSString *currentPhoneNumber;
@property (nonatomic, assign, readonly) BOOL chatListWillLayOut;
@property (nonatomic, copy) NSString *pendingBotStartLink;
@property (nonatomic, copy) NSString *pendingInviteLink;
@property (nonatomic, copy) NSString *pendingLanguagePackId;

- (void)applyKnownAuthState;
- (void)notePendingNotificationChatId:(int64_t)chatId threadId:(int64_t)threadId;
- (void)openPendingNotificationChat;
- (void)openChatFromNotification:(int64_t)chatId;
- (void)openChatFromNotification:(int64_t)chatId focusMessageId:(int64_t)messageId;
- (void)openChatFromNotification:(int64_t)chatId focusMessageId:(int64_t)messageId threadId:(int64_t)threadId;

@end
