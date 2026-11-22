#import <Foundation/Foundation.h>
#import "TGRootContent.h"

@protocol TGRootItem <NSObject>

@property (nonatomic, readonly, assign) BOOL current;
@property (nonatomic, readonly, assign) BOOL isAccount;
@property (nonatomic, readonly, assign) BOOL isLink;
@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, assign) BOOL removable;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) NSInteger unread;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGRootBridge <NSObject>

- (TGRootContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)showsSuggestions;
- (BOOL)showsLogout;
- (BOOL)showsStories;
- (NSString *)displayName;
- (NSString *)connectionStatus;
- (id)profileAvatar;
- (NSString *)proxyDetail;
- (NSString *)premiumSummary;
- (NSString *)versionFooter;
- (void)addAccount;
- (void)changeProfilePhoto;
- (void)confirmLogout;
- (void)openAppLanguage;
- (void)openAppearance;
- (void)openChatFolders;
- (void)openData;
- (void)openDevices;
- (void)openFAQ;
- (void)openMessageTags;
- (void)openMyAccount;
- (void)openMyProfile;
- (void)openMyStories;
- (void)openNotifications;
- (void)openPremium;
- (void)openPrivacy;
- (void)openPrivacyPolicy;
- (void)openProxy;
- (void)openPublicPostSearch;
- (void)openRecentCalls;
- (void)openSavedMessages;
- (void)openStars;
- (void)openSupport;
- (void)openVerifiedAccounts;
- (void)selectItem:(id<TGRootItem>)item;
- (void)dismissItem:(id<TGRootItem>)item;
- (void)removeItem:(id<TGRootItem>)item;

@end
