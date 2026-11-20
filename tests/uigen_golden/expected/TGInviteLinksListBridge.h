#import <Foundation/Foundation.h>
#import "TGInviteLinksBridge.h"

@class NSDictionary;

@protocol TGInviteLinksListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectLinksModel:(NSDictionary *)model;
- (void)removeLinksModel:(NSDictionary *)model;
- (void)selectPrimaryModel:(NSDictionary *)model;
- (void)selectRequestsModel:(NSDictionary *)model;
- (void)selectRevokedModel:(NSDictionary *)model;
- (void)removeRevokedModel:(NSDictionary *)model;
- (BOOL)canManageFlag;
- (NSString *)primaryFooter;
- (NSString *)requestsHeader;
- (NSString *)requestsFooter;
- (NSString *)linksFooter;
- (BOOL)hasRequests;
- (BOOL)hasLinks;
- (BOOL)hasRevokedLinks;
- (void)createTapped;

@end

@interface TGInviteLinksListItem : NSObject <TGInviteLinksItem>

@property (nonatomic, strong) id image;
@property (nonatomic, assign) BOOL isAction;
@property (nonatomic, assign) BOOL isDestructive;
@property (nonatomic, assign) BOOL isLink;
@property (nonatomic, assign) BOOL isLinkPlain;
@property (nonatomic, assign) BOOL isRequest;
@property (nonatomic, assign) BOOL isRequestPlain;
@property (nonatomic, copy) NSString *removeTitle;
@property (nonatomic, assign) NSInteger rowId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGInviteLinksListBridge : NSObject <TGInviteLinksBridge>

@property (nonatomic, weak) id<TGInviteLinksListHandler> handler;
@property (nonatomic, copy) NSArray *linksModels;
@property (nonatomic, copy) NSArray *primaryModels;
@property (nonatomic, copy) NSArray *requestsModels;
@property (nonatomic, copy) NSArray *revokedModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
