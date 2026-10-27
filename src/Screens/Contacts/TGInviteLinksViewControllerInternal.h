#import <UIKit/UIKit.h>
#import "TGInviteLinksViewController.h"
#import "TGActionSheet.h"

static const NSInteger kInviteSubscriptionPriceAlertTag = 7813;

extern const NSInteger kInviteRequestPageLimit;

@interface TGInviteLinksViewController () <UIAlertViewDelegate, UIActionSheetDelegate>
@property (nonatomic, strong) UIActionSheet *createSheet;
@property (nonatomic, strong) NSString *primaryLink;
@property (nonatomic, strong) NSArray *links;
@property (nonatomic, strong) NSArray *revokedLinks;
@property (nonatomic, strong) NSArray *requests;
@property (nonatomic, assign) NSInteger requestTotal;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, strong) NSDictionary *pendingLink;
@property (nonatomic, strong) NSDictionary *pendingRequest;
@property (nonatomic, strong) NSDictionary *editingLink;
@property (nonatomic, strong) UIView *expiryPanel;
@property (nonatomic, strong) UIDatePicker *expiryPicker;
@property (nonatomic, strong) NSDictionary *nextRequestOffset;
@property (nonatomic, strong) id pendingJoinRequestsObserverToken;
@property (nonatomic, assign) BOOL canManage;
@property (nonatomic, assign) BOOL loadingMoreRequests;
@property (nonatomic, assign) NSInteger requestsGeneration;
@property (nonatomic, assign) NSInteger outstanding;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) BOOL busy;

- (void)stepFinishedWithFailure:(BOOL)failure;
- (NSArray *)secondaryLinksFrom:(NSArray *)links;
- (UIView *)sheetHostView;
@end

@interface TGInviteLinksViewController (Loading)

- (void)reload;
- (BOOL)canLoadMoreRequests;
- (void)loadMoreRequests;

@end

@interface TGInviteLinksViewController (Formatting)

- (NSString *)shortLink:(NSString *)link;
- (NSString *)titleForLink:(NSDictionary *)link;
- (NSString *)subtitleForLink:(NSDictionary *)link revoked:(BOOL)revoked;
- (NSString *)subtitleForRequest:(NSDictionary *)request;

@end

@interface TGInviteLinksViewController (LinkActions)

- (void)copyLink:(NSString *)link;
- (void)shareLink:(NSString *)link;
- (void)showSheetForPrimaryLink;
- (void)showSheetForLink:(NSDictionary *)link revoked:(BOOL)revoked;
- (void)failedWithMessage:(NSString *)message;
- (void)replacePrimaryLink;
- (void)revokeLink:(NSDictionary *)link;
- (void)deleteRevokedLink:(NSDictionary *)link;
- (void)confirmDeleteAllRevoked;
- (void)showSheetForRequest:(NSDictionary *)request;
- (void)processRequest:(NSDictionary *)request approve:(BOOL)approve;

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

- (NSArray *)editSheetActionsForLink:(NSDictionary *)link;
- (void)applyEditAction:(NSString *)action toLink:(NSDictionary *)editing;
- (void)showEditSheetForLink:(NSDictionary *)link;
- (NSString *)nameOfLink:(NSDictionary *)link;
- (void)askUsesForLink:(NSDictionary *)link;
- (void)presentExpiryPickerForLink:(NSDictionary *)link;
- (void)dismissExpiryPicker;
- (void)commitExpiryPicker;
- (void)askNameForLink:(NSDictionary *)link;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex;
- (void)applySubscriptionRenameToLink:(NSDictionary *)link name:(NSString *)name;
- (void)applyEditToLink:(NSDictionary *)link
				   name:(NSString *)name
		 expirationDate:(NSInteger)expirationDate
			memberLimit:(NSInteger)memberLimit
	   requiresApproval:(BOOL)requiresApproval;

@end
