#import <Foundation/Foundation.h>
#import "TGRootBridge.h"

@class NSDictionary;

@protocol TGRootListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectAccountRowsModel:(NSDictionary *)model;
- (void)removeAccountRowsModel:(NSDictionary *)model;
- (void)selectSuggestionRowsModel:(NSDictionary *)model;
- (void)dismissSuggestionRowsModel:(NSDictionary *)model;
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

@end

@interface TGRootListItem : NSObject <TGRootItem>

@property (nonatomic, assign) BOOL current;
@property (nonatomic, assign) BOOL isAccount;
@property (nonatomic, assign) BOOL isLink;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, assign) BOOL removable;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) NSInteger unread;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGRootListBridge : NSObject <TGRootBridge>

@property (nonatomic, weak) id<TGRootListHandler> handler;
@property (nonatomic, copy) NSArray *accountRowsModels;
@property (nonatomic, copy) NSArray *suggestionRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
