#import <UIKit/UIKit.h>
#import "TDLib.h"
#import "TGGroupMembersViewController.h"
#import "TGGroupMembersListBridge.h"
#import "TGGroupMemberRow.h"
#import "TGGroupMembersFilter.h"
#import "TGGroupMemberAction.h"

@interface TGGroupMembersViewController () <TGGroupMembersListHandler, UIActionSheetDelegate, UIAlertViewDelegate>

@property (nonatomic, strong) TGGroupMembersListBridge *list;
@property (nonatomic, assign) NSInteger mode;
@property (nonatomic, copy) NSArray *members;
@property (nonatomic, copy) NSArray *searchResults;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, assign) NSInteger totalCount;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, strong) TDChat *groupChat;
@property (nonatomic, strong) TDBasicGroup *groupBasicGroup;
@property (nonatomic, strong) TDSupergroup *groupSupergroup;
@property (nonatomic, strong) TDSupergroupFullInfo *groupSupergroupFullInfo;
@property (nonatomic, strong) TDChatAdministratorRights *myRights;
@property (nonatomic, assign) TGGroupMemberStatus myStatus;
@property (nonatomic, copy) NSArray *manageActions;
@property (nonatomic, assign) int64_t pendingUserId;
@property (nonatomic, strong) id chatMemberObserverToken;
@property (nonatomic, strong) id userStatusObserverToken;
@property (nonatomic, copy) void (^pendingLoadCompletion)(TGGroupMembersModels *container, NSError *error);

@end

@interface TGGroupMembersViewController (Filter)

- (NSArray *)modeTitles ;
- (void)selectMode:(NSInteger)value ;
- (TGGroupMembersFilter)listFilterForMode:(NSInteger)mode ;
- (TGGroupMembersFilter)searchFilterForMode:(NSInteger)mode ;
- (NSString *)emptyTextForMode:(NSInteger)mode ;
- (NSString *)emptyHelpForMode:(NSInteger)mode ;
- (BOOL)hasSearchQuery ;
- (void)searchChanged:(NSString *)text ;
- (void)runSearch ;
- (void)restoreListAfterSearch ;

@end

@interface TGGroupMembersViewController (Rows)

- (NSArray *)displayModels ;
- (void)publishModels ;
- (void)selectModel:(TGGroupMemberRow *)model ;
- (void)longPressModel:(TGGroupMemberRow *)model ;
- (NSString *)screenTitle ;
- (NSString *)sectionCaption ;
- (BOOL)hasManageActions ;
- (BOOL)isLoading ;
- (BOOL)loadFailed ;
- (BOOL)hasMoreMembers ;
- (BOOL)emptyState ;
- (NSArray *)rows ;
- (TGGroupMemberRow *)memberWithUserId:(int64_t)userId ;
- (NSInteger)rowIndexForUser:(int64_t)userId ;
- (NSString *)rowIdentifierForUserId:(int64_t)userId ;
- (BOOL)status:(TGGroupMemberStatus)status belongsToMode:(NSInteger)mode ;
- (void)replaceMemberAtIndex:(NSInteger)index withMember:(TGGroupMemberRow *)member ;
- (void)refreshRowForUser:(int64_t)userId ;

@end

@interface TGGroupMembersViewController (Loading)

- (void)loadModelsWithCompletion:(void (^)(TGGroupMembersModels *container, NSError *error))completion ;
- (void)finishLoad ;
- (void)reload ;
- (void)loadMoreMembers ;
- (void)loadMore ;
- (void)loadGroupInfo ;
- (void)observeChatMemberUpdates ;

@end

@interface TGGroupMembersViewController (Manage)

- (BOOL)isSupergroup ;
- (NSArray *)availableManageActions ;
- (NSString *)titleForManageAction:(TGGroupManageAction)action ;
- (void)manageTapped ;
- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex ;
- (void)performManageAction:(TGGroupManageAction)action ;
- (void)upgradeToSupergroupThen:(void (^)(void))then ;
- (BOOL)iAmCreator ;
- (BOOL)iMayInviteUsers ;
- (BOOL)iMayRestrictMembers ;
- (BOOL)iMayChangeInfo ;
- (BOOL)iMayPromoteMembers ;
- (BOOL)iMayDeleteMessages ;
- (void)beginTransferOwnershipToUser:(int64_t)userId name:(NSString *)name ;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex ;

@end

@interface TGGroupMembersViewController (MemberMenu)

- (void)openProfileForUserId:(int64_t)userId name:(NSString *)name ;
- (void)presentMemberMenuForUserId:(int64_t)userId ;
- (NSDictionary *)menuItemForAction:(TGGroupMemberAction)action ;
- (NSArray *)actionsForMember:(TGGroupMemberRow *)member ;
- (BOOL)actionNeedsSupergroup:(TGGroupMemberAction)action ;
- (void)openRightsEditorForUser:(int64_t)userId name:(NSString *)name
					restricting:(BOOL)restricting ;
- (void)openBanScreenForUser:(int64_t)userId name:(NSString *)name ;
- (void)performAction:(TGGroupMemberAction)action onMember:(TGGroupMemberRow *)member ;

@end

@interface TGGroupMembersViewController (MemberChanges)

- (void)runDismiss:(int64_t)userId ;
- (void)runUnrestrict:(int64_t)userId ;
- (void)runUnban:(int64_t)userId ;
- (void)runRemove:(int64_t)userId ;
- (void)runDeleteMessages:(int64_t)userId ;

@end

@interface TGGroupMembersViewController (Alerts)

- (void)confirmDestructive:(NSString *)message ok:(NSString *)ok fromRect:(CGRect)rect
					   run:(void (^)(void))run ;
- (void)confirmDestructive:(NSString *)message ok:(NSString *)ok fromBarButtonItem:(UIBarButtonItem *)barButtonItem
					   run:(void (^)(void))run ;
- (void)confirmAlert:(NSString *)message ok:(NSString *)ok run:(void (^)(void))run ;
- (void)presentTwoStepVerificationRequirement ;
- (void)presentOwnershipTransferTooFreshAlert:(BOOL)sessionTooFresh retryAfterSeconds:(NSInteger)retryAfterSeconds ;
- (void)finishWithSuccess:(BOOL)ok failureText:(NSString *)failureText
				   userId:(int64_t)userId ;

@end
