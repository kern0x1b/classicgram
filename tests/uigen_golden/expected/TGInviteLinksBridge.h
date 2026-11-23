#import <Foundation/Foundation.h>
#import "TGInviteLinksContent.h"

@protocol TGInviteLinksItem <NSObject>

@property (nonatomic, readonly, strong) id image;
@property (nonatomic, readonly, assign) BOOL isAction;
@property (nonatomic, readonly, assign) BOOL isDestructive;
@property (nonatomic, readonly, assign) BOOL isLink;
@property (nonatomic, readonly, assign) BOOL isLinkPlain;
@property (nonatomic, readonly, assign) BOOL isRequest;
@property (nonatomic, readonly, assign) BOOL isRequestPlain;
@property (nonatomic, readonly, copy) NSString *removeTitle;
@property (nonatomic, readonly, assign) NSInteger rowId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGInviteLinksBridge <NSObject>

- (TGInviteLinksContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canManageFlag;
- (NSString *)primaryFooter;
- (NSString *)requestsHeader;
- (NSString *)requestsFooter;
- (NSString *)linksFooter;
- (BOOL)hasRequests;
- (BOOL)hasLinks;
- (BOOL)hasRevokedLinks;
- (void)createTapped;
- (void)selectItem:(id<TGInviteLinksItem>)item;
- (void)removeItem:(id<TGInviteLinksItem>)item;

@end
