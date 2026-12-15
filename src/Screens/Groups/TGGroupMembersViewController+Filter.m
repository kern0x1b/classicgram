#import "TGGroupMembersViewController.h"
#import "TGSearchDebounce.h"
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

@implementation TGGroupMembersViewController (Filter)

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

- (TGGroupMembersFilter)listFilterForMode:(NSInteger)mode {
	switch (mode) {
		case 0:
			return TGGroupMembersFilterRecent;
		case 1:
			return TGGroupMembersFilterAdministrators;
		case 2:
			return TGGroupMembersFilterBanned;
		case 3:
			return TGGroupMembersFilterRestricted;
	}
	return TGGroupMembersFilterRecent;
}

- (TGGroupMembersFilter)searchFilterForMode:(NSInteger)mode {
	switch (mode) {
		case 0:
			return TGGroupMembersFilterMembers;
		case 1:
			return TGGroupMembersFilterAdministrators;
		case 2:
			return TGGroupMembersFilterBanned;
		case 3:
			return TGGroupMembersFilterRestricted;
	}
	return TGGroupMembersFilterMembers;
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


@end
