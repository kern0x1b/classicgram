#import "TGGroupMembersViewController.h"
#import "TGGroupMembersListBridge.h"
#import "TGGroupMemberFields.h"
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

@implementation TGGroupMembersViewController (Loading)

- (void)loadModelsWithCompletion:(void (^)(TGGroupMembersModels *container, NSError *error))completion {
	self.pendingLoadCompletion = completion;
	[self loadGroupInfo];
	[self observeChatMemberUpdates];
	[self reload];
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

@end
