#import <Foundation/Foundation.h>
#import "TGLinkJoinsBridge.h"

@class TDChatInviteLinkMember;

@protocol TGLinkJoinsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDChatInviteLinkMember *)model;
- (NSString *)headerText;
- (BOOL)hasMore;
- (void)loadMore;

@end

@interface TGLinkJoinsListItem : NSObject <TGLinkJoinsItem>

@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) TDChatInviteLinkMember *model;

@end

@interface TGLinkJoinsListBridge : NSObject <TGLinkJoinsBridge>

@property (nonatomic, weak) id<TGLinkJoinsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
