#import <Foundation/Foundation.h>
#import "TGInviteFriendsContent.h"

@protocol TGInviteFriendsItem <NSObject>

@property (nonatomic, readonly, assign) BOOL hasPhone;
@property (nonatomic, readonly, assign) BOOL noPhone;
@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGInviteFriendsBridge <NSObject>

- (TGInviteFriendsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canInvite;
- (NSString *)inviteButtonTitle;
- (void)invite;
- (void)selectItem:(id<TGInviteFriendsItem>)item;

@end
