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

@implementation TGGroupMembersViewController (MemberMenu)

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
			[actions addObject:@(TGGroupMemberActionTransferOwnership)];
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

- (void)performAction:(TGGroupMemberAction)action onMember:(TGGroupMemberRow *)member {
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
		case TGGroupMemberActionDismiss: {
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
		case TGGroupMemberActionDeleteMessages: {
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
		case TGGroupMemberActionRemove: {
			[self confirmDestructive:TGStr_GroupMembers_ConfirmRemove(name)
								  ok:TGStr_Appearance_RemoveTheme()
							fromRect:[self rectForRowWithIdentifier:[self rowIdentifierForUserId:userId]]
								 run:^{
					TGGroupMembersViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf runRemove:userId];
				}];
			return;
		}
	}
}


@end
