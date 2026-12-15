#import <UIKit/UIKit.h>
#import "TGInviteLinksViewController.h"
#import "TGActionSheet.h"

@class TDChatInviteLink;
@class TDChatJoinRequest;

static const NSInteger kInviteSubscriptionPriceAlertTag = 7813;

extern const NSInteger kInviteRequestPageLimit;

@interface TGInviteLinksViewController () <UIAlertViewDelegate, UIActionSheetDelegate>
@property (nonatomic, strong) UIActionSheet *createSheet;
@property (nonatomic, strong) NSString *primaryLink;
@property (nonatomic, strong) NSArray<TDChatInviteLink *> *links;
@property (nonatomic, strong) NSArray<TDChatInviteLink *> *revokedLinks;
@property (nonatomic, strong) NSArray<TDChatJoinRequest *> *requests;
@property (nonatomic, assign) NSInteger requestTotal;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, strong) TDChatInviteLink *pendingLink;
@property (nonatomic, assign) CGRect sheetAnchorRect;
@property (nonatomic, strong) TDChatJoinRequest *pendingRequest;
@property (nonatomic, strong) TDChatInviteLink *editingLink;
@property (nonatomic, strong) TDChatJoinRequest *nextRequestOffset;
@property (nonatomic, strong) id pendingJoinRequestsObserverToken;
@property (nonatomic, assign) BOOL canManage;
@property (nonatomic, assign) BOOL loadingMoreRequests;
@property (nonatomic, assign) BOOL requestsMoreFailed;
@property (nonatomic, assign) NSInteger requestsGeneration;
@property (nonatomic, assign) NSInteger outstanding;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) BOOL busy;

- (void)stepFinishedWithFailure:(BOOL)failure;
- (NSArray<TDChatInviteLink *> *)secondaryLinksFrom:(NSArray<TDChatInviteLink *> *)links;
- (UIView *)sheetHostView;
- (void)refreshModels;
@end

@interface TGInviteLinksViewController (Loading)

- (void)reload;
- (BOOL)canLoadMoreRequests;
- (void)loadMoreRequests;

@end

@interface TGInviteLinksViewController (Formatting)

- (NSString *)shortLink:(NSString *)link;
- (NSString *)titleForLink:(TDChatInviteLink *)link;
- (NSString *)subtitleForLink:(TDChatInviteLink *)link revoked:(BOOL)revoked;
- (NSString *)subtitleForRequest:(TDChatJoinRequest *)request;

@end

@interface TGInviteLinksViewController (LinkActions)

- (void)copyLink:(NSString *)link;
- (void)shareLink:(NSString *)link anchor:(CGRect)anchor;
- (void)showSheetForPrimaryLink;
- (void)showSheetForLink:(TDChatInviteLink *)link revoked:(BOOL)revoked;
- (void)failedWithTitle:(NSString *)title message:(NSString *)message;
- (void)replacePrimaryLink;
- (void)revokeLink:(TDChatInviteLink *)link;
- (void)deleteRevokedLink:(TDChatInviteLink *)link;
- (void)confirmDeleteAllRevoked;
- (void)showSheetForRequest:(TDChatJoinRequest *)request;
- (void)processRequest:(TDChatJoinRequest *)request approve:(BOOL)approve;

@end

@interface TGInviteLinksViewController (Creation)

- (void)createLink;
- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index;
- (void)askSubscriptionPrice;
- (void)createSubscriptionLinkWithStarCount:(int64_t)starCount;
- (void)createLinkExpiring:(NSInteger)expirationDate limit:(NSInteger)memberLimit
		  requiresApproval:(BOOL)requiresApproval;

@end

@interface TGInviteLinksViewController (Editing)

- (NSArray *)editSheetActionsForLink:(TDChatInviteLink *)link;
- (void)applyEditAction:(NSString *)action toLink:(TDChatInviteLink *)editing;
- (void)showEditSheetForLink:(TDChatInviteLink *)link;
- (NSString *)nameOfLink:(TDChatInviteLink *)link;
- (void)askUsesForLink:(TDChatInviteLink *)link;
- (void)presentExpiryPickerForLink:(TDChatInviteLink *)link;
- (CGRect)rectForLinkRow:(TDChatInviteLink *)link revoked:(BOOL)revoked;
- (CGRect)rectForRowInSection:(NSString *)section key:(NSString *)key;
- (void)askNameForLink:(TDChatInviteLink *)link;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex;
- (void)applySubscriptionRenameToLink:(TDChatInviteLink *)link name:(NSString *)name;
- (void)applyEditToLink:(TDChatInviteLink *)link
				   name:(NSString *)name
		 expirationDate:(NSInteger)expirationDate
			memberLimit:(NSInteger)memberLimit
	   requiresApproval:(BOOL)requiresApproval;

@end
