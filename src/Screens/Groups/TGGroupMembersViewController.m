#import "TGGroupMembersViewController.h"
#import "TGSearchDebounce.h"
#import "TGGroupMembersListBridge.h"
#import "TGGroupMemberFields.h"
#import "TGGroupMemberRow.h"
#import "TGGroupMembersViewControllerInternal.h"
#import "TGMembersStatusText.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGAlertView.h"
#import "TGPopupMenu.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationCatalog.h"
#import "TGTableRow.h"
#import "TGClient+ChatState.h"
#import "TGClient+Groups.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Privacy.h"
#import "TGContactsService.h"
#import "TDLib.h"
#import "TDError.h"
#import "TGOwnershipTransferWaitText.h"
#import "TGTheme.h"
#import "TGProfileViewController.h"
#import "TGMemberRightsViewController.h"
#import "TGGroupAddMembersViewController.h"
#import "TGGroupPublicLinkViewController.h"
#import "TGPrivacyViewController.h"
#import "TGGroupMembersViewControllerCategories.h"

const NSInteger kMemberPageSize = 50;
const NSInteger kMemberDurationDay = 86400;
const NSInteger kMemberDurationWeek = 604800;
const NSInteger kMemberDurationMonth = 2592000;

NSString *TGMembersDurationText(NSInteger untilDate) {
	if (untilDate <= 0)
		return TGStr_MessageTimer_Forever();
	return [TGDateUtils stringForDateAndTime:(int)untilDate];
}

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

@implementation TGGroupMembersViewController

- (instancetype)init {
	TGGroupMembersListBridge *list = [[TGGroupMembersListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_members = [NSArray array];
	}
	return self;
}

- (void)viewDidLoad {
	self.mode = (self.initialMode >= 0 && self.initialMode < (NSInteger)[self modeTitles].count) ? self.initialMode : 0;
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[super viewDidLoad];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[TGPopupMenu dismiss];
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	[TGPopupMenu dismiss];
	if (_chatMemberObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_chatMemberObserverToken];
	if (_userStatusObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userStatusObserverToken];
}

#pragma mark - list bridge

- (void)loadModelsWithCompletion:(void (^)(TGGroupMembersModels *container, NSError *error))completion {
	self.pendingLoadCompletion = completion;
	[self loadGroupInfo];
	[self observeChatMemberUpdates];
	[self reload];
}

- (NSArray *)displayModels {
	if ([self rows].count > 0)
		return [self rows];
	if (self.failed)
		return @[ [TGGroupMemberRow retryRow] ];
	if (![self emptyState])
		return @[];
	NSString *title = [self hasSearchQuery] ? TGStr_ChatList_Search_NoResults() : [self emptyTextForMode:self.mode];
	NSString *help = [self hasSearchQuery] ? TGStr_Contacts_Search_NoResults() : [self emptyHelpForMode:self.mode];
	return @[ [TGGroupMemberRow emptyRowWithTitle:title help:help] ];
}

- (void)publishModels {
	self.list.models = [self displayModels];
	[self refreshScreen];
}

- (void)finishLoad {
	if (self.pendingLoadCompletion) {
		void (^completion)(TGGroupMembersModels *, NSError *) = self.pendingLoadCompletion;
		self.pendingLoadCompletion = nil;
		TGGroupMembersModels *container = [[TGGroupMembersModels alloc] init];
		container.models = [self displayModels];
		completion(container, nil);
		return;
	}
	[self publishModels];
}

- (void)selectModel:(TGGroupMemberRow *)model {
	if (TGGroupMemberIsRetry(model)) {
		[self reload];
		return;
	}
	if (model.isChat)
		return;
	int64_t userId = model.identifier;
	if (!userId)
		return;
	[self openProfileForUserId:userId name:TGGroupMemberName(model.name)];
}

- (void)longPressModel:(TGGroupMemberRow *)model {
	[self presentMemberMenuForUserId:model.identifier];
}

#pragma mark - derived content

- (NSString *)screenTitle {
	NSInteger count = self.groupSupergroup ? self.groupSupergroupFullInfo.memberCount : self.groupBasicGroup.memberCount;
	if (self.mode == 0 && count > 0)
		return TGStr_Conversation_StatusMembers(count);
	return [[self modeTitles] objectAtIndex:(NSUInteger)self.mode];
}

- (NSArray *)modeTitles {
	return [NSArray arrayWithObjects:TGStr_Compose_ChannelMembers(),
		TGStr_Channel_Management_Title(),
		TGStr_GroupMembers_ModeBanned(),
		TGStr_GroupMembers_ModeRestricted(), nil];
}

- (NSString *)sectionCaption {
	if ([self hasSearchQuery])
		return TGStr_GroupMembers_SectionSearchResults();
	switch (self.mode) {
		case 0:
			return TGStr_GroupMembers_SectionMembers();
		case 1:
			return TGStr_GroupMembers_SectionAdministrators();
		case 2:
			return TGStr_GroupRemoved_UsersSectionTitle();
		case 3:
			return TGStr_GroupMembers_SectionRestrictedUsers();
	}
	return TGStr_GroupMembers_SectionMembers();
}

- (BOOL)hasManageActions {
	return [self availableManageActions].count != 0;
}

- (BOOL)isLoading {
	return self.loading;
}

- (BOOL)loadFailed {
	return self.failed;
}

- (BOOL)hasMoreMembers {
	return ![self hasSearchQuery] && self.totalCount > (NSInteger)self.members.count;
}

- (BOOL)emptyState {
	return !self.loading && self.loaded && !self.failed && [self rows].count == 0;
}

#pragma mark - modes

- (void)selectMode:(NSInteger)value {
	if (self.mode == value)
		return;
	self.mode = value;
	[self reload];
}

- (TGGroupMembersFilter)listFilterForMode:(NSInteger)mode {
	switch (mode) {
		case 0:
			return @"recent";
		case 1:
			return TGGroupMembersFilterAdministrators;
		case 2:
			return TGGroupMembersFilterBanned;
		case 3:
			return @"restricted";
	}
	return @"recent";
}

- (TGGroupMembersFilter)searchFilterForMode:(NSInteger)mode {
	switch (mode) {
		case 0:
			return @"members";
		case 1:
			return TGGroupMembersFilterAdministrators;
		case 2:
			return TGGroupMembersFilterBanned;
		case 3:
			return @"restricted";
	}
	return @"members";
}

- (NSString *)emptyTextForMode:(NSInteger)mode {
	switch (mode) {
		case 0:
			return TGStr_GroupMembers_EmptyMembers();
		case 1:
			return TGStr_GroupMembers_EmptyAdmins();
		case 2:
			return TGStr_GroupMembers_EmptyBanned();
		case 3:
			return TGStr_GroupMembers_EmptyRestricted();
	}
	return TGStr_GroupMembers_EmptyMembers();
}

- (NSString *)emptyHelpForMode:(NSInteger)mode {
	switch (mode) {
		case 0:
			return TGStr_GroupMembers_EmptyHelpMembers();
		case 1:
			return TGStr_GroupMembers_EmptyHelpAdmins();
		case 2:
			return TGStr_GroupMembers_EmptyHelpBanned();
		case 3:
			return TGStr_GroupMembers_EmptyHelpRestricted();
	}
	return TGStr_GroupMembers_EmptyHelpMembers();
}

- (BOOL)hasSearchQuery {
	return [[self.query stringByTrimmingCharactersInSet:
				   [NSCharacterSet whitespaceAndNewlineCharacterSet]] length] != 0;
}

#pragma mark - search

- (void)searchChanged:(NSString *)text {
	self.query = text;
	[self tg_cancelSearch:@selector(runSearch)];
	if (![self hasSearchQuery]) {
		[self restoreListAfterSearch];
		return;
	}
	[self tg_scheduleSearch:@selector(runSearch)];
}

- (void)runSearch {
	NSString *text = [self.query stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!text.length) {
		[self restoreListAfterSearch];
		return;
	}
	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGGroupService searchMembersInGroup:self.chatId
								  query:text
								 filter:[self searchFilterForMode:self.mode]
								  limit:kMemberPageSize
							 completion:^(NSArray *members, TDError *error) {
								 TGGroupMembersViewController *strongSelf = weakSelf;
								 if (!strongSelf || strongSelf.generation != generation)
									 return;
								 strongSelf.loading = NO;
								 strongSelf.loaded = YES;
								 strongSelf.failed = error != nil;
								 strongSelf.searchResults = [members isKindOfClass:NSArray.class] ? members : [NSArray array];
								 [strongSelf finishLoad];
							 }];
}

- (void)restoreListAfterSearch {
	self.searchResults = nil;
	if (self.loading) {
		[self publishModels];
		return;
	}
	if (self.members.count == 0) {
		[self reload];
		return;
	}
	[self publishModels];
}

#pragma mark - loading

- (NSArray *)rows {
	if (self.searchResults)
		return self.searchResults;
	return self.members ?: [NSArray array];
}

- (void)reload {
	self.generation++;
	NSInteger generation = self.generation;
	self.loaded = NO;
	self.failed = NO;
	self.loading = YES;
	self.loadingMore = NO;
	self.totalCount = 0;
	self.members = [NSArray array];
	self.searchResults = nil;
	[self refreshScreen];

	if ([self hasSearchQuery]) {
		[self runSearch];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGGroupService membersInGroup:self.chatId
							filter:[self listFilterForMode:self.mode]
							offset:0
							 limit:kMemberPageSize
						completion:^(NSArray *members, NSInteger totalCount, TDError *error) {
							TGGroupMembersViewController *strongSelf = weakSelf;
							if (!strongSelf || strongSelf.generation != generation)
								return;
							strongSelf.loading = NO;
							if (error) {
								strongSelf.failed = YES;
								[strongSelf finishLoad];
								return;
							}
							strongSelf.loaded = YES;
							strongSelf.members = members;
							strongSelf.totalCount = totalCount;
							[strongSelf finishLoad];
						}];
}

- (void)loadMoreMembers {
	[self loadMore];
}

- (void)loadMore {
	if (self.loadingMore || self.loading || [self hasSearchQuery])
		return;
	if (self.totalCount <= (NSInteger)self.members.count)
		return;

	self.loadingMore = YES;
	NSInteger generation = self.generation;
	NSInteger offset = (NSInteger)self.members.count;
	__weak typeof(self) weakSelf = self;
	[TGGroupService membersInGroup:self.chatId
							filter:[self listFilterForMode:self.mode]
							offset:offset
							 limit:kMemberPageSize
						completion:^(NSArray *members, NSInteger totalCount, TDError *error) {
							TGGroupMembersViewController *strongSelf = weakSelf;
							if (!strongSelf || strongSelf.generation != generation)
								return;
							strongSelf.loadingMore = NO;
							if (error)
								return;
							if (members.count == 0) {
								strongSelf.totalCount = (NSInteger)strongSelf.members.count;
								[strongSelf publishModels];
								return;
							}
							NSMutableArray *combined = [strongSelf.members mutableCopy];
							[combined addObjectsFromArray:members];
							strongSelf.members = combined;
							strongSelf.totalCount = totalCount;
							[strongSelf publishModels];
						}];
}

- (void)loadGroupInfo {
	__weak typeof(self) weakSelf = self;
	[TGGroupService groupInfoForChatId:self.chatId completion:^(TDChat *chat, TDBasicGroup *basicGroup, __unused TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!error) {
			strongSelf.groupChat = chat;
			strongSelf.groupBasicGroup = basicGroup;
			strongSelf.groupSupergroup = supergroup;
			strongSelf.groupSupergroupFullInfo = supergroupFullInfo;
			[strongSelf refreshScreen];
		}
	}];

	[TGGroupService myMemberInGroup:self.chatId
						 completion:^(TDChatMember *member, TDError *error) {
							 TGGroupMembersViewController *strongSelf = weakSelf;
							 if (!strongSelf)
								 return;
							 if (member)
								 strongSelf.myRights = TGGroupsAdministratorRightsOf(member.status);
							 if (member)
								 strongSelf.myStatus = TGGroupsMemberStatusOf(member.status);
							 [strongSelf refreshScreen];
						 }];
}

- (void)observeChatMemberUpdates {
	__weak typeof(self) weakSelf = self;
	self.chatMemberObserverToken = [TGChatMemberDidChange observeOnMainQueue:^(TGChatMemberDidChangePayload *payload) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		if (!payload.userId)
			return;
		[strongSelf refreshRowForUser:payload.userId];
	}];

	self.userStatusObserverToken = [TGUserStatusDidChange
		observeOnMainQueue:^(TGUserStatusDidChangePayload *payload) {
			TGGroupMembersViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			int64_t userId = payload.userId;
			if (!userId || [strongSelf rowIndexForUser:userId] < 0)
				return;
			[strongSelf refreshRowForUser:userId];
		}];
}

- (TGGroupMemberRow *)memberWithUserId:(int64_t)userId {
	for (TGGroupMemberRow *member in [self rows]) {
		if (member.identifier == userId)
			return member;
	}
	return nil;
}

- (NSInteger)rowIndexForUser:(int64_t)userId {
	NSArray *rows = [self rows];
	for (NSInteger i = 0; i < rows.count; i++) {
		TGGroupMemberRow *member = [rows objectAtIndex:i];
		if (member.identifier == userId)
			return (NSInteger)i;
	}
	return -1;
}

- (NSString *)rowIdentifierForUserId:(int64_t)userId {
	return [NSString stringWithFormat:@"section1_%lld", (long long)userId];
}

- (BOOL)status:(TGGroupMemberStatus)status belongsToMode:(NSInteger)mode {
	switch (mode) {
		case 0:
			return ![status isEqualToString:@"banned"] && ![status isEqualToString:@"left"];
		case 1:
			return status == TGGroupMemberStatusAdministrator || status == TGGroupMemberStatusCreator;
		case 2:
			return status == TGGroupMemberStatusBanned;
		case 3:
			return status == TGGroupMemberStatusRestricted;
		default:
			return status != TGGroupMemberStatusBanned && status != TGGroupMemberStatusLeft;
	}
	return ![status isEqualToString:@"banned"] && ![status isEqualToString:@"left"];
}

- (void)replaceMemberAtIndex:(NSInteger)index withMember:(TGGroupMemberRow *)member {
	NSMutableArray *rows = [[self rows] mutableCopy];
	if (index < 0 || index >= (NSInteger)rows.count)
		return;
	if (member)
		[rows replaceObjectAtIndex:(NSUInteger)index withObject:member];
	else
		[rows removeObjectAtIndex:(NSUInteger)index];

	if (self.searchResults)
		self.searchResults = rows;
	else {
		self.members = rows;
		if (!member && self.totalCount > 0)
			self.totalCount--;
	}
	[self publishModels];
}

- (void)refreshRowForUser:(int64_t)userId {
	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGGroupService memberOfUser:userId
						  inGroup:self.chatId
					   completion:^(TDChatMember *member, TDError *error) {
						   TGGroupMembersViewController *strongSelf = weakSelf;
						   if (!strongSelf || strongSelf.generation != generation)
							   return;
						   NSInteger index = [strongSelf rowIndexForUser:userId];
						   if (index < 0)
							   return;
						   if (error)
							   return;
						   if (!member) {
							   [strongSelf replaceMemberAtIndex:index withMember:nil];
							   return;
						   }
						   TGGroupMemberRow *row = [TGGroupService memberRowForChatMember:member];
						   if (![strongSelf status:row.status belongsToMode:strongSelf.mode]) {
							   [strongSelf replaceMemberAtIndex:index withMember:nil];
							   return;
						   }
						   [strongSelf replaceMemberAtIndex:index withMember:row];
					   }];
}

#pragma mark - profile

- (void)openProfileForUserId:(int64_t)userId name:(NSString *)name {
	[self.view endEditing:YES];
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUserId:userId completion:^(TDChat *chat, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGProfileViewController showProfileForChatId:chat.identifier
											   userId:userId
												title:name
									 inNavigation:strongSelf.navigationController];
	}];
}

#pragma mark - manage menu

- (BOOL)isSupergroup {
	return self.groupSupergroup != nil;
}

- (NSArray *)availableManageActions {
	if (!self.groupChat)
		return [NSArray array];

	NSMutableArray *actions = [NSMutableArray array];
	if ([self iMayInviteUsers])
		[actions addObject:@"addMembers"];
	if ([self isSupergroup] && [self iMayRestrictMembers])
		[actions addObject:@"defaultPermissions"];
	if ([self isSupergroup] && [self iMayChangeInfo])
		[actions addObject:@"publicLink"];
	if (![self isSupergroup] && self.myStatus == TGGroupMemberStatusCreator)
		[actions addObject:@"upgrade"];
	return actions;
}

- (NSString *)titleForManageAction:(TGGroupManageAction)action {
	switch (action) {
		case TGGroupManageActionAddMembers:
			return TGStr_Group_Members_AddMembers();
		case TGGroupManageActionDefaultPermissions:
			return TGStr_GroupInfo_Permissions();
		case TGGroupManageActionPublicLink: {
			NSString *current = self.groupSupergroup.usernames.editableUsername;
			return current.length
				? TGStr_Group_PublicLinkWithUsername(current)
				: TGStr_GroupInfo_PublicLink();
		}
		case TGGroupManageActionUpgrade:
			return TGStr_GroupInfo_ConvertToSupergroup();
	}
	return TGStr_GroupInfo_ConvertToSupergroup();
}

- (void)manageTapped {
	NSArray *actions = [self availableManageActions];
	if (actions.count == 0)
		return;
	self.manageActions = actions;

	[self.view endEditing:YES];
	NSMutableArray *otherTitles = [NSMutableArray array];
	for (NSNumber *action in actions)
		[otherTitles addObject:[self titleForManageAction:(TGGroupManageAction)action.integerValue]];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	[sheet tg_showFromBarButtonItem:self.navigationItem.rightBarButtonItem
							 inView:self.navigationController.view];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == actionSheet.cancelButtonIndex)
		return;
	if (buttonIndex < 0 || buttonIndex >= (NSInteger)self.manageActions.count)
		return;
	[self performManageAction:(TGGroupManageAction)[[self.manageActions objectAtIndex:(NSUInteger)buttonIndex] integerValue]];
}

- (void)performManageAction:(TGGroupManageAction)action {
	__weak typeof(self) weakSelf = self;
	UINavigationController *navigation = self.navigationController;
	if ([action isEqualToString:@"addMembers"]) {
		TGGroupAddMembersViewController *picker =
			[[TGGroupAddMembersViewController alloc] initWithChatId:self.chatId];
		picker.onAdded = ^{
			TGGroupMembersViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf loadGroupInfo];
			[strongSelf reload];
		};
		[navigation pushViewController:picker animated:YES];
		return;
	}
	if ([action isEqualToString:@"defaultPermissions"]) {
		TGMemberRightsViewController *editor = [[TGMemberRightsViewController alloc]
			initWithDefaultPermissionsOfChat:self.chatId];
		[navigation pushViewController:editor animated:YES];
		return;
	}
	if ([action isEqualToString:@"publicLink"]) {
		TGGroupPublicLinkViewController *editor = [[TGGroupPublicLinkViewController alloc]
			initWithChatId:self.chatId
				  username:self.groupSupergroup.usernames.editableUsername
				 isChannel:self.groupSupergroup.isChannel];
		editor.onChanged = ^{
			TGGroupMembersViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf loadGroupInfo];
		};
		[navigation pushViewController:editor animated:YES];
		return;
	}
	if ([action isEqualToString:@"upgrade"]) {
		[self confirmDestructive:TGStr_Group_UpgradeConfirmation()
							  ok:TGStr_Gift_Upgrade_Upgrade()
			   fromBarButtonItem:self.navigationItem.rightBarButtonItem
							 run:^{
				TGGroupMembersViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf loadGroupInfo];
				[strongSelf reload];
			};
			[navigation pushViewController:picker animated:YES];
			return;
		}
		case TGGroupManageActionDefaultPermissions: {
			TGMemberRightsViewController *editor = [[TGMemberRightsViewController alloc]
				initWithDefaultPermissionsOfChat:self.chatId];
			[navigation pushViewController:editor animated:YES];
			return;
		}
		case TGGroupManageActionPublicLink: {
			TGGroupPublicLinkViewController *editor = [[TGGroupPublicLinkViewController alloc]
				initWithChatId:self.chatId
					  username:self.groupSupergroup.usernames.editableUsername
					 isChannel:self.groupSupergroup.isChannel];
			editor.onChanged = ^{
				TGGroupMembersViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf loadGroupInfo];
			};
			[navigation pushViewController:editor animated:YES];
			return;
		}
		case TGGroupManageActionUpgrade:
			[self confirm:TGStr_Group_UpgradeConfirmation()
					   ok:TGStr_Gift_Upgrade_Upgrade()
				destructive:YES run:^{
					TGGroupMembersViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf upgradeToSupergroupThen:nil];
				}];
			return;
	}
}

- (void)upgradeToSupergroupThen:(void (^)(void))then {
	__weak typeof(self) weakSelf = self;
	[TGGroupService upgradeBasicGroupWithChatId:self.chatId
							   completion:^(TDChat *chat, TDError *error) {
								   int64_t newChatId = chat.identifier;
								   TGGroupMembersViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (error) {
									   [[[TGAlertView alloc] initWithTitle:TGStr_Error_Group_Upgrade() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
									   return;
								   }
								   strongSelf.chatId = newChatId;
								   strongSelf.groupChat = nil;
								   strongSelf.groupBasicGroup = nil;
								   strongSelf.groupSupergroup = nil;
								   strongSelf.groupSupergroupFullInfo = nil;
								   if (strongSelf.onChatUpgraded)
									   strongSelf.onChatUpgraded(newChatId);
								   [TGGroupService groupInfoForChatId:newChatId completion:^(TDChat *chat, TDBasicGroup *basicGroup, __unused TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
									   TGGroupMembersViewController *innerSelf = weakSelf;
									   if (!innerSelf)
										   return;
									   if (!error) {
										   innerSelf.groupChat = chat;
										   innerSelf.groupBasicGroup = basicGroup;
										   innerSelf.groupSupergroup = supergroup;
										   innerSelf.groupSupergroupFullInfo = supergroupFullInfo;
										   [innerSelf refreshScreen];
									   }
									   [TGGroupService myMemberInGroup:newChatId completion:^(TDChatMember *member, TDError *error) {
										   TGGroupMembersViewController *last = weakSelf;
										   if (!last)
											   return;
										   if (member)
											   last.myRights = TGGroupsAdministratorRightsOf(member.status);
										   if (member)
											   last.myStatus = TGGroupsMemberStatusOf(member.status);
										   [last reload];
										   if (then)
											   then();
									   }];
								   }];
							   }];
}

- (BOOL)iAmCreator {
	return self.myStatus == TGGroupMemberStatusCreator;
}

- (BOOL)iMayInviteUsers {
	return [self iAmCreator] || self.myRights.canInviteUsers;
}

- (BOOL)iMayRestrictMembers {
	return [self iAmCreator] || self.myRights.canRestrictMembers;
}

- (BOOL)iMayChangeInfo {
	return [self iAmCreator] || self.myRights.canChangeInfo;
}

- (BOOL)iMayPromoteMembers {
	return [self iAmCreator] || self.myRights.canPromoteMembers;
}

- (BOOL)iMayDeleteMessages {
	return [self iAmCreator] || self.myRights.canDeleteMessages;
}

#pragma mark - member menu

- (void)presentMemberMenuForUserId:(int64_t)userId {
	TGGroupMemberRow *member = [self memberWithUserId:userId];
	if (!member)
		return;
	NSArray *actions = [self actionsForMember:member];
	if (actions.count == 0)
		return;

	[self.view endEditing:YES];

	NSMutableArray *items = [NSMutableArray array];
	for (NSNumber *action in actions)
		[items addObject:[self menuItemForAction:(TGGroupMemberAction)action.integerValue]];

	UIView *host = self.navigationController.view;
	CGRect row = [self rectForRowWithIdentifier:[self rowIdentifierForUserId:userId]];
	CGRect hostRow = [self.tableView convertRect:row toView:host];
	CGPoint point = CGPointMake(CGRectGetMidX(hostRow), CGRectGetMidY(hostRow));
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:point inView:host
				  onChoice:^(NSInteger index, NSString *title) {
					  TGGroupMembersViewController *strongSelf = weakSelf;
					  if (!strongSelf || index < 0 || index >= (NSInteger)actions.count)
						  return;
					  [strongSelf performAction:(TGGroupMemberAction)[[actions objectAtIndex:(NSUInteger)index] integerValue] onMember:member];
				  }];
}

- (NSDictionary *)menuItemForAction:(TGGroupMemberAction)action {
	switch (action) {
		case TGGroupMemberActionPromote:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_GroupMembers_ActionPromoteToAdmin(), @"title",
				@"edit", @"icon", nil];
		case TGGroupMemberActionEditRights:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_GroupInfo_ActionEditAdmin(), @"title",
				@"edit", @"icon", nil];
		case TGGroupMemberActionEditRestrictions:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_GroupMembers_ActionEditRestrictions(), @"title",
				@"edit", @"icon", nil];
		case TGGroupMemberActionDismiss:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_Channel_Moderator_AccessLevelRevoke(), @"title",
				@"edit", @"icon", nil];
		case TGGroupMemberActionTransferOwnership:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_GroupMembers_ActionTransferOwnership(), @"title",
				@"edit", @"icon",
				[NSNumber numberWithBool:YES], @"destructive", nil];
		case TGGroupMemberActionRestrict:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_GroupInfo_ActionRestrict(), @"title", @"mute", @"icon", nil];
		case TGGroupMemberActionUnrestrict:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_GroupMembers_ActionLiftRestrictions(), @"title",
				@"unmute", @"icon", nil];
		case TGGroupMemberActionUnban:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_Channel_BanUser_Unban(), @"title", @"unmute", @"icon", nil];
		case TGGroupMemberActionBan:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_Conversation_ContextMenuBanFull(), @"title", @"delete", @"icon",
				[NSNumber numberWithBool:YES], @"destructive", nil];
		case TGGroupMemberActionDeleteMessages:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_Chat_AdminActionSheet_DeleteAllMessages(), @"title",
				@"delete", @"icon",
				[NSNumber numberWithBool:YES], @"destructive", nil];
		case TGGroupMemberActionRemove:
			return [NSDictionary dictionaryWithObjectsAndKeys:
					TGStr_GroupMembers_ActionRemoveFromGroup(), @"title",
				@"delete", @"icon",
				[NSNumber numberWithBool:YES], @"destructive", nil];
	}
	return nil;
}

- (NSArray *)actionsForMember:(TGGroupMemberRow *)member {
	BOOL canEdit = member.canBeEdited;
	int64_t userId = member.identifier;

	if (member.isChat)
		return [NSArray array];
	if (member.isOwner)
		return [NSArray array];
	if (userId == 0)
		return [NSArray array];

	NSMutableArray *actions = [NSMutableArray array];
	BOOL mayRestrict = [self iMayRestrictMembers];
	BOOL mayPromote = [self iMayPromoteMembers];
	BOOL mayDelete = [self iMayDeleteMessages];

	if (member.status == TGGroupMemberStatusBanned) {
		if (mayRestrict)
			[actions addObject:@(TGGroupMemberActionUnban)];
		if (mayDelete)
			[actions addObject:@(TGGroupMemberActionDeleteMessages)];
		return actions;
	}

	if (member.status == TGGroupMemberStatusRestricted) {
		if (mayRestrict) {
			[actions addObject:@(TGGroupMemberActionEditRestrictions)];
			[actions addObject:@(TGGroupMemberActionUnrestrict)];
			[actions addObject:@(TGGroupMemberActionBan)];
		}
		return actions;
	}

	if (member.status == TGGroupMemberStatusAdministrator) {
		if (canEdit && mayPromote) {
			[actions addObject:@(TGGroupMemberActionEditRights)];
			[actions addObject:@(TGGroupMemberActionDismiss)];
		}
		if (self.myStatus == TGGroupMemberStatusCreator)
			[actions addObject:@"transferOwnership"];
		if (mayRestrict && canEdit)
			[actions addObject:@(TGGroupMemberActionRemove)];
		return actions;
	}

	if (mayPromote)
		[actions addObject:@(TGGroupMemberActionPromote)];
	if (mayRestrict) {
		[actions addObject:@(TGGroupMemberActionRestrict)];
		[actions addObject:@(TGGroupMemberActionBan)];
		[actions addObject:@(TGGroupMemberActionRemove)];
	}
	return actions;
}

- (BOOL)actionNeedsSupergroup:(TGGroupMemberAction)action {
	if (!self.groupChat || [self isSupergroup])
		return NO;
	return action == TGGroupMemberActionRestrict || action == TGGroupMemberActionEditRestrictions || action == TGGroupMemberActionUnrestrict;
}

- (void)openRightsEditorForUser:(int64_t)userId name:(NSString *)name
					restricting:(BOOL)restricting {
	TGMemberRightsViewController *editor = [[TGMemberRightsViewController alloc]
		initWithChatId:self.chatId
				userId:userId
				  name:name
		   restricting:restricting];
	editor.basicGroupAdmin = !restricting && ![self isSupergroup];
	__weak typeof(self) weakSelf = self;
	editor.onSaved = ^{
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshRowForUser:userId];
		[strongSelf loadGroupInfo];
	};
	if (!restricting && self.myStatus == TGGroupMemberStatusCreator) {
		editor.canTransferOwnership = YES;
		editor.onTransferOwnership = ^{
			TGGroupMembersViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf.navigationController popToViewController:strongSelf animated:YES];
			[strongSelf beginTransferOwnershipToUser:userId name:name];
		};
	}
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)openBanScreenForUser:(int64_t)userId name:(NSString *)name {
	TGMemberRightsViewController *editor = [[TGMemberRightsViewController alloc]
		initForBanningWithChatId:self.chatId
						  userId:userId
							name:name];
	__weak typeof(self) weakSelf = self;
	editor.onSaved = ^{
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshRowForUser:userId];
		[strongSelf loadGroupInfo];
	};
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)performAction:(NSString *)action onMember:(TGGroupMemberRow *)member {
	int64_t userId = member.identifier;
	NSString *name = member.name;
	if (!name.length)
		name = TGStr_GroupMembers_FallbackName();
	__weak typeof(self) weakSelf = self;

	if ([self actionNeedsSupergroup:action]) {
		if (self.myStatus != TGGroupMemberStatusCreator) {
			[[[TGAlertView alloc] initWithTitle:nil
										message:TGStr_GroupMembers_RequiresSupergroupUpgrade()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		[self confirmDestructive:TGStr_Group_UpgradeConfirmation()
							  ok:TGStr_Gift_Upgrade_Upgrade()
						fromRect:[self rectForRowWithIdentifier:[self rowIdentifierForUserId:userId]]
							 run:^{
				TGGroupMembersViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf upgradeToSupergroupThen:^{
					TGGroupMembersViewController *innerSelf = weakSelf;
					if (!innerSelf)
						return;
					[innerSelf performAction:action onMember:member];
				}];
			}];
		return;
	}

	switch (action) {
		case TGGroupMemberActionPromote:
		case TGGroupMemberActionEditRights:
			[self openRightsEditorForUser:userId name:name restricting:NO];
			return;
		case TGGroupMemberActionEditRestrictions:
			[self openRightsEditorForUser:userId name:name restricting:YES];
			return;
		case TGGroupMemberActionDismiss:
			[self confirm:TGStr_GroupMembers_ConfirmDismissAdmin(name)
					   ok:TGStr_Channel_Management_DismissAdmin()
				destructive:NO run:^{
					TGGroupMembersViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf runDismiss:userId];
				}];
			return;
		case TGGroupMemberActionRestrict:
			[self openRightsEditorForUser:userId name:name restricting:YES];
			return;
		case TGGroupMemberActionUnrestrict:
			[self runUnrestrict:userId];
			return;
		case TGGroupMemberActionUnban:
			[self runUnban:userId];
			return;
		case TGGroupMemberActionTransferOwnership:
			[self beginTransferOwnershipToUser:userId name:name];
			return;
		case TGGroupMemberActionBan:
			[self openBanScreenForUser:userId name:name];
			return;
		case TGGroupMemberActionDeleteMessages:
			[self confirm:TGStr_GroupMembers_ConfirmDeleteMessages(name)
					   ok:TGStr_Common_Delete()
				destructive:YES run:^{
					TGGroupMembersViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf runDeleteMessages:userId];
				}];
			return;
		case TGGroupMemberActionRemove:
			[self confirm:TGStr_GroupMembers_ConfirmRemove(name)
					   ok:TGStr_Appearance_RemoveTheme()
				destructive:YES run:^{
					TGGroupMembersViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf runRemove:userId];
				}];
			return;
	}
	if ([action isEqualToString:@"editRestrictions"]) {
		[self openRightsEditorForUser:userId name:name restricting:YES];
		return;
	}
	if ([action isEqualToString:@"dismiss"]) {
		[self confirmAlert:TGStr_GroupMembers_ConfirmDismissAdmin(name)
						ok:TGStr_Channel_Management_DismissAdmin()
					   run:^{
				TGGroupMembersViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf runDismiss:userId];
			}];
		return;
	}
	if ([action isEqualToString:@"restrict"]) {
		[self openRightsEditorForUser:userId name:name restricting:YES];
		return;
	}
	if ([action isEqualToString:@"unrestrict"]) {
		[self runUnrestrict:userId];
		return;
	}
	if ([action isEqualToString:@"unban"]) {
		[self runUnban:userId];
		return;
	}
	if ([action isEqualToString:@"transferOwnership"]) {
		[self beginTransferOwnershipToUser:userId name:name];
		return;
	}
	if ([action isEqualToString:@"ban"]) {
		[self openBanScreenForUser:userId name:name];
		return;
	}
	if ([action isEqualToString:@"deleteMessages"]) {
		[self confirmDestructive:TGStr_GroupMembers_ConfirmDeleteMessages(name)
							  ok:TGStr_Common_Delete()
						fromRect:[self rectForRowWithIdentifier:[self rowIdentifierForUserId:userId]]
							 run:^{
				TGGroupMembersViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf runDeleteMessages:userId];
			}];
		return;
	}

	[self confirmDestructive:TGStr_GroupMembers_ConfirmRemove(name)
						  ok:TGStr_Appearance_RemoveTheme()
					fromRect:[self rectForRowWithIdentifier:[self rowIdentifierForUserId:userId]]
						 run:^{
			TGGroupMembersViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf runRemove:userId];
		}];
}

#pragma mark - confirmations

- (void)confirmDestructive:(NSString *)message ok:(NSString *)ok fromRect:(CGRect)rect
					   run:(void (^)(void))run {
	[TGActionSheet confirmDestructiveWithTitle:message
							  destructiveTitle:ok
									  fromRect:rect
										inView:self.tableView
									completion:run
									 cancelled:nil];
}

- (void)confirmDestructive:(NSString *)message ok:(NSString *)ok fromBarButtonItem:(UIBarButtonItem *)barButtonItem
					   run:(void (^)(void))run {
	[TGActionSheet confirmDestructiveWithTitle:message
							  destructiveTitle:ok
							 fromBarButtonItem:barButtonItem
										inView:self.navigationController.view
									completion:run
									 cancelled:nil];
}

- (void)confirmAlert:(NSString *)message ok:(NSString *)ok run:(void (^)(void))run {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:nil
				  message:message
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:ok
		  completionBlock:^(bool okPressed) {
			  if (okPressed && run)
				  run();
		  }];
	[alert show];
}

- (void)presentTwoStepVerificationRequirement {
	__weak typeof(self) weakSelf = self;
	NSString *requirements = TGStr_OwnershipTransfer_SecurityRequirements();
	TGAlertView *alert = [[TGAlertView alloc]
						  initWithTitle:TGStr_OwnershipTransfer_SecurityCheck()
								message:requirements
					   cancelButtonTitle:TGStr_Common_Cancel()
						   okButtonTitle:TGStr_OwnershipTransfer_SetupTwoStepAuth()
						 completionBlock:^(bool okPressed) {
							 TGGroupMembersViewController *strongSelf = weakSelf;
							 if (!okPressed || !strongSelf)
								 return;
							 [strongSelf.navigationController pushViewController:[[TGTwoStepViewController alloc] init]
																		animated:YES];
						 }];
	[alert show];
}

- (void)presentOwnershipTransferTooFreshAlert:(BOOL)sessionTooFresh retryAfterSeconds:(NSInteger)retryAfterSeconds {
	NSString *durationText = TGOwnershipTransferRetryDurationText(retryAfterSeconds);
	NSString *tooFreshText = sessionTooFresh ? TGStr_OwnershipTransfer_SessionTooFreshFormat(durationText) : TGStr_OwnershipTransfer_PasswordTooFreshFormat(durationText);
	TGAlertView *alert = [[TGAlertView alloc]
						  initWithTitle:TGStr_OwnershipTransfer_SecurityCheck()
								message:tooFreshText
							 delegate:nil
						cancelButtonTitle:TGStr_Common_OK()
						otherButtonTitles:nil];
	[alert show];
}

- (void)finishWithSuccess:(BOOL)ok failureText:(NSString *)failureText
				   userId:(int64_t)userId {
	if (!ok) {
		[[[TGAlertView alloc] initWithTitle:nil
									message:failureText
								   delegate:nil
						  cancelButtonTitle:TGStr_Common_OK()
						  otherButtonTitles:nil] show];
		return;
	}
	[self loadGroupInfo];
	[self refreshRowForUser:userId];
}

#pragma mark - member requests

- (void)runDismiss:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService setMemberStatusWithChatId:self.chatId
								 memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								   status:[[TDChatMemberStatusMember alloc] initWithMemberUntilDate:0]
							   completion:^(TDOk *result, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotDismissAdministrator()
					   userId:userId];
	}];
}

- (void)runUnrestrict:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService defaultPermissionsInGroup:self.chatId
						   completion:^(TDChatPermissions *permissions, TDError *error) {
							   TGGroupMembersViewController *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   if (error) {
								   [strongSelf finishWithSuccess:NO failureText:TGStr_GroupMembers_CouldNotLiftRestrictions() userId:userId];
								   return;
							   }
							   TDChatPermissions *allowed = permissions;
							   [TGGroupService setMemberStatusWithChatId:strongSelf.chatId
																memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
																  status:[[TDChatMemberStatusRestricted alloc] initWithIsMember:YES restrictedUntilDate:0 permissions:allowed]
															  completion:^(TDOk *result, TDError *error) {
										   TGGroupMembersViewController *innerSelf = weakSelf;
										   if (!innerSelf)
											   return;
										   NSString *failure = TGStr_GroupMembers_CouldNotLiftRestrictions();
										   [innerSelf finishWithSuccess:error == nil failureText:failure userId:userId];
									   }];
						   }];
}

- (void)beginTransferOwnershipToUser:(int64_t)userId name:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[TGGroupService canTransferOwnershipWithCompletion:^(TDCanTransferOwnershipResult *result, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Group_OwnershipTransfer_Title() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		if (result.kind == TDCanTransferOwnershipResultKindCanTransferOwnershipResultPasswordNeeded) {
			[strongSelf presentTwoStepVerificationRequirement];
			return;
		}
		if (result.kind == TDCanTransferOwnershipResultKindCanTransferOwnershipResultPasswordTooFresh) {
			[strongSelf presentOwnershipTransferTooFreshAlert:NO
				retryAfterSeconds:((TDCanTransferOwnershipResultPasswordTooFresh *)result).retryAfter];
			return;
		}
		if (result.kind == TDCanTransferOwnershipResultKindCanTransferOwnershipResultSessionTooFresh) {
			[strongSelf presentOwnershipTransferTooFreshAlert:YES
				retryAfterSeconds:((TDCanTransferOwnershipResultSessionTooFresh *)result).retryAfter];
			return;
		}
		if (!strongSelf.groupChat) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Group_OwnershipTransfer_Title() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		NSString *group = strongSelf.groupChat.title;
		NSString *description = TGStr_Group_OwnershipTransfer_DescriptionInfo(group, name);
		[strongSelf confirmDestructive:description
									ok:TGStr_Channel_OwnershipTransfer_ChangeOwner()
							  fromRect:[strongSelf rectForRowWithIdentifier:[strongSelf rowIdentifierForUserId:userId]]
								   run:^{
							 TGGroupMembersViewController *innerSelf = weakSelf;
							 if (!innerSelf)
								 return;
							 innerSelf.pendingUserId = userId;
							 UIAlertView *prompt = [[TGAlertView alloc]
									 initWithTitle:TGStr_Channel_OwnershipTransfer_EnterPassword()
										   message:TGStr_Channel_OwnershipTransfer_EnterPasswordText()
										  delegate:innerSelf
								 cancelButtonTitle:TGStr_Common_Cancel()
								 otherButtonTitles:TGStr_OwnershipTransfer_Transfer(), nil];
							 prompt.alertViewStyle = UIAlertViewStyleSecureTextInput;
							 [prompt show];
						 }];
	}];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex || self.pendingUserId == 0)
		return;
	NSString *password = [alertView textFieldAtIndex:0].text;
	int64_t userId = self.pendingUserId;
	self.pendingUserId = 0;
	if (!password.length)
		return;

	__weak typeof(self) weakSelf = self;
	[TGGroupService transferOwnershipWithChatId:self.chatId
										 userId:userId
									   password:password
									 completion:^(TDOk *result, TDError *error) {
							  TGGroupMembersViewController *strongSelf = weakSelf;
							  if (!strongSelf)
								  return;
							  if (error) {
								  NSString *message = error.message.length
									  ? error.message
									  : TGStr_TwoStepAuth_EnterPasswordInvalid();
								  TGAlertView *alert = [[TGAlertView alloc]
										  initWithTitle:nil
												message:message
											   delegate:nil
									  cancelButtonTitle:TGStr_Common_OK()
									  otherButtonTitles:nil];
								  [alert show];
								  return;
							  }
							  strongSelf.myStatus = TGGroupMemberStatusAdministrator;
							  [strongSelf loadGroupInfo];
							  [strongSelf reload];
						  }];
}

- (void)runUnban:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService setMemberStatusWithChatId:self.chatId
								 memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								   status:[[TDChatMemberStatusLeft alloc] init]
							   completion:^(TDOk *result, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotLiftThisBan()
					   userId:userId];
	}];
}

- (void)runRemove:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService setMemberStatusWithChatId:self.chatId
								 memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								   status:[[TDChatMemberStatusLeft alloc] init]
							   completion:^(TDOk *result, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotRemoveThisMember()
					   userId:userId];
	}];
}

- (void)runDeleteMessages:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService deleteMessagesBySenderWithChatId:self.chatId
								   senderId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								 completion:^(TDOk *result, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotDeleteMessages()
					   userId:userId];
	}];
}

@end
