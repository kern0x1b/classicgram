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

@implementation TGGroupMembersViewController (Rows)

- (NSArray *)displayModels {
	if ([self rows].count > 0)
		return [self rows];
	if (self.failed)
		return @[ @{ @"retry": @YES } ];
	if (![self emptyState])
		return @[];
	NSString *title = [self hasSearchQuery] ? TGStr_ChatList_Search_NoResults() : [self emptyTextForMode:self.mode];
	NSString *help = [self hasSearchQuery] ? TGStr_Contacts_Search_NoResults() : [self emptyHelpForMode:self.mode];
	return @[ @{ @"empty": @YES, @"emptyTitle": title ?: @"", @"emptyHelp": help ?: @"" } ];
}

- (void)publishModels {
	self.list.models = [self displayModels];
	[self refreshScreen];
}

- (void)selectModel:(NSDictionary *)model {
	if (TGGroupMemberIsRetry(model)) {
		[self reload];
		return;
	}
	if ([[model objectForKey:@"isChat"] boolValue])
		return;
	int64_t userId = TGMembersUserId(model);
	if (!userId)
		return;
	[self openProfileForUserId:userId name:TGGroupMemberName([model objectForKey:@"name"])];
}

- (void)longPressModel:(NSDictionary *)model {
	[self presentMemberMenuForUserId:TGMembersUserId(model)];
}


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

- (NSString *)rowIdentifierForUserId:(int64_t)userId {
	return [NSString stringWithFormat:@"section1_%lld", (long long)userId];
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
						   NSDictionary *row = [TGGroupService memberRowForChatMember:member];
						   NSString *status = TGMembersString(row, @"status");
						   if (![strongSelf status:status belongsToMode:strongSelf.mode]) {
							   [strongSelf replaceMemberAtIndex:index withMember:nil];
							   return;
						   }
						   [strongSelf replaceMemberAtIndex:index withMember:row];
					   }];
}


@end
