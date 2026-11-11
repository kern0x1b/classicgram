#import "TGGroupMembersDataSource.h"

@class TDBasicGroup;
@class TDChat;
@class TDSupergroup;
@class TDSupergroupFullInfo;

@interface TGGroupMembersDataSource ()

@property (nonatomic, assign) NSInteger mode;
@property (nonatomic, strong) NSArray *members;
@property (nonatomic, strong) NSArray *searchResults;
@property (nonatomic, strong) NSString *query;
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
@property (nonatomic, strong) NSString *myStatus;
@property (nonatomic, strong) NSArray *manageActions;
@property (nonatomic, assign) int64_t pendingUserId;
@property (nonatomic, strong) id chatMemberObserverToken;
@property (nonatomic, strong) id userStatusObserverToken;

- (NSArray *)rows;
- (NSDictionary *)memberWithUserId:(int64_t)userId;
- (NSString *)rowIdentifierForUserId:(int64_t)userId;
- (void)reload;
- (void)loadGroupInfo;
- (void)refreshRowForUser:(int64_t)userId;
- (void)replaceMemberAtIndex:(NSInteger)index withMember:(NSDictionary *)member;
@end

@interface TGGroupMembersDataSource (Actions) <UIActionSheetDelegate, UIAlertViewDelegate>

- (NSArray *)availableManageActions;
- (NSString *)titleForManageAction:(NSString *)action;
- (void)performManageAction:(NSString *)action;
- (BOOL)isSupergroup;
- (BOOL)iMay:(NSString *)right;
- (void)upgradeToSupergroupThen:(void (^)(void))then;
- (void)presentMemberMenuForUserId:(int64_t)userId;
- (void)confirm:(NSString *)message ok:(NSString *)ok destructive:(BOOL)destructive run:(void (^)(void))run;
- (void)confirmWithTitle:(NSString *)title message:(NSString *)message ok:(NSString *)ok destructive:(BOOL)destructive run:(void (^)(void))run;
- (void)finishWithSuccess:(BOOL)ok failureText:(NSString *)failureText userId:(int64_t)userId;

@end
