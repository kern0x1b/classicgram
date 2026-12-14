#import <UIKit/UIKit.h>
#import "TDLib.h"
#import "TGGroupMembersViewController.h"
#import "TGGroupMembersListBridge.h"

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
@property (nonatomic, strong) NSDictionary *myRights;
@property (nonatomic, copy) NSString *myStatus;
@property (nonatomic, copy) NSArray *manageActions;
@property (nonatomic, assign) int64_t pendingUserId;
@property (nonatomic, strong) id chatMemberObserverToken;
@property (nonatomic, strong) id userStatusObserverToken;
@property (nonatomic, copy) void (^pendingLoadCompletion)(NSArray *models, NSError *error);

@end

@interface TGGroupMembersViewController (Filter)

- (NSArray *)modeTitles ;
- (void)selectMode:(NSInteger)value ;
- (NSString *)listFilterForMode:(NSInteger)mode ;
- (NSString *)searchFilterForMode:(NSInteger)mode ;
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
- (void)selectModel:(NSDictionary *)model ;
- (void)longPressModel:(NSDictionary *)model ;
- (NSString *)screenTitle ;
- (NSString *)sectionCaption ;
- (BOOL)hasManageActions ;
- (BOOL)isLoading ;
- (BOOL)loadFailed ;
- (BOOL)hasMoreMembers ;
- (BOOL)emptyState ;
- (NSArray *)rows ;
- (NSDictionary *)memberWithUserId:(int64_t)userId ;
- (NSInteger)rowIndexForUser:(int64_t)userId ;
- (NSString *)rowIdentifierForUserId:(int64_t)userId ;
- (BOOL)status:(NSString *)status belongsToMode:(NSInteger)mode ;
- (void)replaceMemberAtIndex:(NSInteger)index withMember:(NSDictionary *)member ;
- (void)refreshRowForUser:(int64_t)userId ;

@end

@interface TGGroupMembersViewController (Loading)

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion ;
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
- (NSString *)titleForManageAction:(NSString *)action ;
- (void)manageTapped ;
- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex ;
- (void)performManageAction:(NSString *)action ;
- (void)upgradeToSupergroupThen:(void (^)(void))then ;
- (BOOL)iMay:(NSString *)right ;
- (void)beginTransferOwnershipToUser:(int64_t)userId name:(NSString *)name ;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex ;

@end

@interface TGGroupMembersViewController (MemberMenu)

- (void)openProfileForUserId:(int64_t)userId name:(NSString *)name ;
- (void)presentMemberMenuForUserId:(int64_t)userId ;
- (NSDictionary *)menuItemForAction:(NSString *)action ;
- (NSArray *)actionsForMember:(NSDictionary *)member ;
- (BOOL)actionNeedsSupergroup:(NSString *)action ;
- (void)openRightsEditorForUser:(int64_t)userId name:(NSString *)name
					restricting:(BOOL)restricting ;
- (void)openBanScreenForUser:(int64_t)userId name:(NSString *)name ;
- (void)performAction:(NSString *)action onMember:(NSDictionary *)member ;

@end

@interface TGGroupMembersViewController (MemberChanges)

- (void)runDismiss:(int64_t)userId ;
- (void)runUnrestrict:(int64_t)userId ;
- (void)runUnban:(int64_t)userId ;
- (void)runRemove:(int64_t)userId ;
- (void)runDeleteMessages:(int64_t)userId ;

@end

@interface TGGroupMembersViewController (Alerts)

- (void)confirm:(NSString *)message ok:(NSString *)ok destructive:(BOOL)destructive
			run:(void (^)(void))run ;
- (void)confirmWithTitle:(NSString *)title
				 message:(NSString *)message
					  ok:(NSString *)ok
			 destructive:(BOOL)destructive
					 run:(void (^)(void))run ;
- (void)presentTwoStepVerificationRequirement ;
- (void)presentOwnershipTransferTooFreshAlert:(BOOL)sessionTooFresh retryAfterSeconds:(NSInteger)retryAfterSeconds ;
- (void)finishWithSuccess:(BOOL)ok failureText:(NSString *)failureText
				   userId:(int64_t)userId ;

@end

