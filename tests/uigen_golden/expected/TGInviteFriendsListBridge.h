#import <Foundation/Foundation.h>
#import "TGInviteFriendsBridge.h"

@class NSDictionary;

@protocol TGInviteFriendsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (BOOL)canInvite;
- (NSString *)inviteButtonTitle;
- (void)invite;

@end

@interface TGInviteFriendsListItem : NSObject <TGInviteFriendsItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) BOOL hasPhone;
@property (nonatomic, assign) BOOL noPhone;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGInviteFriendsListBridge : NSObject <TGInviteFriendsBridge>

@property (nonatomic, weak) id<TGInviteFriendsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
