#import "TDError.h"
#import "TGNotificationCatalog.h"
#import "TGGroupMembersDataSource.h"
#import "TGGroupMembersDataSourceInternal.h"
#import "TGGroupMembersViewController.h"
#import "TGGroupMembersViewControllerInternal.h"
#import "TGGroupMembersScreen.h"
#import "TGMembersStatusText.h"
#import "TGClient+Groups.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "UIView+SafeTint.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreenController.h"
#import "TGClient+ChatState.h"
#import "TDLib.h"
#import "TGClient+Groups.h"
#import "TGContactsService.h"
#import "TGClient+Contacts.h"
#import "TGPopupMenu.h"
#import "TGProfileViewController.h"

const NSInteger kMemberPageSize = 50;
const NSInteger kMemberDurationDay = 86400;
const NSInteger kMemberDurationWeek = 604800;
const NSInteger kMemberDurationMonth = 2592000;

NSString *TGMembersDurationText(NSInteger untilDate) {
	if (untilDate <= 0)
		return TGStr_MessageTimer_Forever();
	return [TGDateUtils stringForDateAndTime:(int)untilDate];
}

@implementation TGGroupMembersDataSource

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	[TGPopupMenu dismiss];
	if (_chatMemberObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_chatMemberObserverToken];
	if (_userStatusObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userStatusObserverToken];
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_members = [NSArray array];
	}
	return self;
}

- (void)startWithMode:(NSInteger)mode {
	NSInteger modeCount = (NSInteger)[self modeTitles].count;
	self.mode = (mode >= 0 && mode < modeCount) ? mode : 0;
	[self loadGroupInfo];
	[self reload];
	[self observeChatMemberUpdates];
}

#pragma mark - modes

- (NSArray *)modeTitles {
	return [NSArray arrayWithObjects:TGStr_Compose_ChannelMembers(),
		TGStr_Channel_Management_Title(),
		TGStr_GroupMembers_ModeBanned(),
		TGStr_GroupMembers_ModeRestricted(), nil];
}

- (void)selectMode:(NSInteger)value {
	if (self.mode == value)
		return;
	self.mode = value;
	[self reload];
}

- (NSString *)listFilterForMode:(NSInteger)mode {
	switch (mode) {
		case 1:
			return @"administrators";
		case 2:
			return @"banned";
		case 3:
			return @"restricted";
		default:
			return @"recent";
	}
}

- (NSString *)searchFilterForMode:(NSInteger)mode {
	switch (mode) {
		case 1:
			return @"administrators";
		case 2:
			return @"banned";
		case 3:
			return @"restricted";
		default:
			return @"members";
	}
}

- (NSString *)emptyTextForMode:(NSInteger)mode {
	switch (mode) {
		case 1:
			return TGStr_GroupMembers_EmptyAdmins();
		case 2:
			return TGStr_GroupMembers_EmptyBanned();
		case 3:
			return TGStr_GroupMembers_EmptyRestricted();
		default:
			return TGStr_GroupMembers_EmptyMembers();
	}
}

- (NSString *)emptyHelpForMode:(NSInteger)mode {
	switch (mode) {
		case 1:
			return TGStr_GroupMembers_EmptyHelpAdmins();
		case 2:
			return TGStr_GroupMembers_EmptyHelpBanned();
		case 3:
			return TGStr_GroupMembers_EmptyHelpRestricted();
		default:
			return TGStr_GroupMembers_EmptyHelpMembers();
	}
}

- (BOOL)hasSearchQuery {
	return [[self.query stringByTrimmingCharactersInSet:
				   [NSCharacterSet whitespaceAndNewlineCharacterSet]] length] != 0;
}

#pragma mark - screen

- (NSString *)screenTitle {
	NSInteger count = self.groupSupergroup ? self.groupSupergroupFullInfo.memberCount : self.groupBasicGroup.memberCount;
	if (self.mode == 0 && count > 0)
		return TGStr_Conversation_StatusMembers(count);
	return [[self modeTitles] objectAtIndex:(NSUInteger)self.mode];
}

- (NSString *)sectionCaption {
	if ([self hasSearchQuery])
		return TGStr_GroupMembers_SectionSearchResults();
	switch (self.mode) {
		case 1:
			return TGStr_GroupMembers_SectionAdministrators();
		case 2:
			return TGStr_GroupRemoved_UsersSectionTitle();
		case 3:
			return TGStr_GroupMembers_SectionRestrictedUsers();
		default:
			return TGStr_GroupMembers_SectionMembers();
	}
}

- (BOOL)hasManageActions {
	return [self availableManageActions].count != 0;
}

- (void)manageTapped {
	NSArray *actions = [self availableManageActions];
	if (actions.count == 0)
		return;
	self.manageActions = actions;

	[self.controller.view endEditing:YES];
	NSMutableArray *otherTitles = [NSMutableArray array];
	for (NSString *action in actions)
		[otherTitles addObject:[self titleForManageAction:action]];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	[sheet tg_showFromBarButtonItem:self.controller.navigationItem.rightBarButtonItem
							 inView:self.controller.navigationController.view];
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

- (void)loadMoreMembers {
	[self loadMore];
}

- (NSArray *)memberRows {
	NSMutableArray *result = [NSMutableArray array];
	for (NSDictionary *member in [self rows]) {
		if (![member isKindOfClass:NSDictionary.class])
			continue;
		[result addObject:[self rowForMember:member]];
	}
	if (result.count > 0)
		return result;

	__weak typeof(self) weakSelf = self;
	if (self.failed) {
		[result addObject:[TGTableRow actionRowWithIdentifier:@"members.retry"
														title:TGStr_Conversation_MessageDialogRetry()
													  enabled:YES
													   action:^{
														   [weakSelf reload];
													   }]];
		return result;
	}
	if (self.loading || !self.loaded)
		return result;

	NSString *title = [self hasSearchQuery] ? TGStr_ChatList_Search_NoResults() : [self emptyTextForMode:self.mode];
	NSString *help = [self hasSearchQuery] ? TGStr_Contacts_Search_NoResults() : [self emptyHelpForMode:self.mode];
	[result addObject:[TGTableRow subtitleRowWithIdentifier:@"members.empty" title:title subtitle:help action:nil]];
	return result;
}

- (TGTableRow *)rowForMember:(NSDictionary *)member {
	int64_t userId = TGMembersUserId(member);
	BOOL isChat = [[member objectForKey:@"isChat"] boolValue];
	NSString *name = TGMembersString(member, @"name");
	if (!name.length)
		name = TGStr_Contacts_UnknownName();
	NSString *identifier = [self rowIdentifierForUserId:userId];
	NSString *subtitle = TGMembersStatusText(member);

	TGTableRow *row = isChat
		? [TGTableRow chatAvatarRowWithIdentifier:identifier title:name subtitle:subtitle chatId:userId action:nil]
		: [TGTableRow avatarRowWithIdentifier:identifier title:name subtitle:subtitle userId:userId action:nil];
	row = [row withTrailingText:TGMembersRoleText(member)];
	if (TGMembersStatusIsOnline(member))
		row = [row withDetailTone:TGTableRowToneAccent];

	__weak typeof(self) weakSelf = self;
	if (!isChat && userId != 0) {
		row = [row tappedWith:^{
			[weakSelf openProfileForUserId:userId name:name];
		}];
	}
	return [row longPressedWith:^{
		[weakSelf presentMemberMenuForUserId:userId];
	}];
}

- (void)openProfileForUserId:(int64_t)userId name:(NSString *)name {
	[self.controller.view endEditing:YES];
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUserId:userId completion:^(TDChat *chat, TDError *error) {
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGProfileViewController showProfileForChatId:chat.identifier
											   userId:userId
												title:name
										 inNavigation:strongSelf.controller.navigationController];
	}];
}

- (NSString *)rowIdentifierForUserId:(int64_t)userId {
	return [NSString stringWithFormat:@"member.%lld", (long long)userId];
}

#pragma mark - search

- (void)searchChanged:(NSString *)text {
	self.query = text;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runSearch)
											   object:nil];
	if (![self hasSearchQuery]) {
		[self restoreListAfterSearch];
		return;
	}
	[self performSelector:@selector(runSearch) withObject:nil afterDelay:0.3f];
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
	[[TGClient shared] searchMembersInGroup:self.controller.chatId
									  query:text
									 filter:[self searchFilterForMode:self.mode]
									  limit:kMemberPageSize
								 completion:^(NSArray *members, TDError *error) {
									 TGGroupMembersDataSource *strongSelf = weakSelf;
									 if (!strongSelf || strongSelf.generation != generation)
										 return;
									 strongSelf.loading = NO;
									 strongSelf.loaded = YES;
									 strongSelf.failed = error != nil;
									 strongSelf.searchResults = [members isKindOfClass:NSArray.class] ? members : [NSArray array];
									 [strongSelf.controller refreshScreen];
								 }];
}

- (void)restoreListAfterSearch {
	self.searchResults = nil;
	if (self.loading) {
		[self.controller refreshScreen];
		return;
	}
	if (self.members.count == 0) {
		[self reload];
		return;
	}
	[self.controller refreshScreen];
}

#pragma mark - loading

- (NSArray *)rows {
	if (self.searchResults)
		return self.searchResults;
	return self.members ?: [NSArray array];
}

- (NSDictionary *)memberWithUserId:(int64_t)userId {
	for (NSDictionary *member in [self rows]) {
		if (![member isKindOfClass:NSDictionary.class])
			continue;
		if (TGMembersUserId(member) == userId)
			return member;
	}
	return nil;
}

- (NSInteger)rowIndexForUser:(int64_t)userId {
	NSArray *rows = [self rows];
	for (NSInteger i = 0; i < rows.count; i++) {
		NSDictionary *member = [rows objectAtIndex:i];
		if (![member isKindOfClass:NSDictionary.class])
			continue;
		if (TGMembersUserId(member) == userId)
			return (NSInteger)i;
	}
	return -1;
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
	[self.controller refreshScreen];

	if ([self hasSearchQuery]) {
		[self runSearch];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] membersInGroup:self.controller.chatId
							   filter:[self listFilterForMode:self.mode]
							   offset:0
								limit:kMemberPageSize
						   completion:^(NSArray *members, NSInteger totalCount, TDError *error) {
							   TGGroupMembersDataSource *strongSelf = weakSelf;
							   if (!strongSelf || strongSelf.generation != generation)
								   return;
							   strongSelf.loading = NO;
							   if (error) {
								   strongSelf.failed = YES;
								   [strongSelf.controller refreshScreen];
								   return;
							   }
							   strongSelf.loaded = YES;
							   strongSelf.members = members;
							   strongSelf.totalCount = totalCount;
							   [strongSelf.controller refreshScreen];
						   }];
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
	[[TGClient shared] membersInGroup:self.controller.chatId
							   filter:[self listFilterForMode:self.mode]
							   offset:offset
								limit:kMemberPageSize
						   completion:^(NSArray *members, NSInteger totalCount, TDError *error) {
							   TGGroupMembersDataSource *strongSelf = weakSelf;
							   if (!strongSelf || strongSelf.generation != generation)
								   return;
							   strongSelf.loadingMore = NO;
							   if (error)
								   return;
							   if (members.count == 0) {
								   strongSelf.totalCount = (NSInteger)strongSelf.members.count;
								   [strongSelf.controller refreshScreen];
								   return;
							   }
							   NSMutableArray *combined = [strongSelf.members mutableCopy];
							   [combined addObjectsFromArray:members];
							   strongSelf.members = combined;
							   strongSelf.totalCount = totalCount;
							   [strongSelf.controller refreshScreen];
						   }];
}

- (void)loadGroupInfo {
	__weak typeof(self) weakSelf = self;
	[TGGroupService groupInfoForChatId:self.controller.chatId completion:^(TDChat *chat, TDBasicGroup *basicGroup, __unused TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!error) {
			strongSelf.groupChat = chat;
			strongSelf.groupBasicGroup = basicGroup;
			strongSelf.groupSupergroup = supergroup;
			strongSelf.groupSupergroupFullInfo = supergroupFullInfo;
			[strongSelf.controller refreshScreen];
		}
	}];

	[TGGroupService myMemberInGroup:self.controller.chatId
										 completion:^(TDChatMember *member, TDError *error) {
											 TGGroupMembersDataSource *strongSelf = weakSelf;
											 if (!strongSelf)
												 return;
											 if (member)
												 strongSelf.myRights = TGGroupsAdministratorRightFlags(member.status);
											 if (member)
												 strongSelf.myStatus = TGGroupsStatusName(member.status);
											 [strongSelf.controller refreshScreen];
										 }];
}

- (void)observeChatMemberUpdates {
	__weak typeof(self) weakSelf = self;
	self.chatMemberObserverToken = [TGChatMemberDidChange observeOnMainQueue:^(TGChatMemberDidChangePayload *payload) {
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.controller.chatId)
			return;
		if (!payload.userId)
			return;
		[strongSelf refreshRowForUser:payload.userId];
	}];

	self.userStatusObserverToken = [TGUserStatusDidChange
		observeOnMainQueue:^(TGUserStatusDidChangePayload *payload) {
			TGGroupMembersDataSource *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			int64_t userId = payload.userId;
			if (!userId || [strongSelf rowIndexForUser:userId] < 0)
				return;
			[strongSelf refreshRowForUser:userId];
		}];
}

- (BOOL)status:(NSString *)status belongsToMode:(NSInteger)mode {
	switch (mode) {
		case 1:
			return [status isEqualToString:@"administrator"] || [status isEqualToString:@"creator"];
		case 2:
			return [status isEqualToString:@"banned"];
		case 3:
			return [status isEqualToString:@"restricted"];
		default:
			return ![status isEqualToString:@"banned"] && ![status isEqualToString:@"left"];
	}
}

- (void)replaceMemberAtIndex:(NSInteger)index withMember:(NSDictionary *)member {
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
	[self.controller refreshScreen];
}

- (void)refreshRowForUser:(int64_t)userId {
	NSInteger generation = self.generation;
	__weak typeof(self) weakSelf = self;
	[TGGroupService memberOfUser:userId
								  inGroup:self.controller.chatId
							   completion:^(TDChatMember *member, TDError *error) {
								   TGGroupMembersDataSource *strongSelf = weakSelf;
								   if (!strongSelf || strongSelf.generation != generation)
									   return;
								   NSInteger index = [strongSelf rowIndexForUser:userId];
								   if (index < 0)
									   return;
								   if (error) {
									   return;
								   }
								   if (!member) {
									   [strongSelf replaceMemberAtIndex:index withMember:nil];
									   return;
								   }
								   NSDictionary *row = [[TGClient shared] memberRowForChatMember:member];
								   NSString *status = TGMembersString(row, @"status");
								   if (![strongSelf status:status belongsToMode:strongSelf.mode]) {
									   [strongSelf replaceMemberAtIndex:index withMember:nil];
									   return;
								   }
								   [strongSelf replaceMemberAtIndex:index withMember:row];
							   }];
}

@end
