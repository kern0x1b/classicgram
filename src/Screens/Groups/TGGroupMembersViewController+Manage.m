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

@implementation TGGroupMembersViewController (Manage)

- (BOOL)isSupergroup {
	return self.groupSupergroup != nil;
}

- (NSArray *)availableManageActions {
	if (!self.groupChat)
		return [NSArray array];

	NSMutableArray *actions = [NSMutableArray array];
	if ([self iMayInviteUsers])
		[actions addObject:@(TGGroupManageActionAddMembers)];
	if ([self isSupergroup] && [self iMayRestrictMembers])
		[actions addObject:@(TGGroupManageActionDefaultPermissions)];
	if ([self isSupergroup] && [self iMayChangeInfo])
		[actions addObject:@(TGGroupManageActionPublicLink)];
	if (![self isSupergroup] && self.myStatus == TGGroupMemberStatusCreator)
		[actions addObject:@(TGGroupManageActionUpgrade)];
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
	switch (action) {
		case TGGroupManageActionAddMembers: {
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
			[self confirmDestructive:TGStr_Group_UpgradeConfirmation()
								  ok:TGStr_Gift_Upgrade_Upgrade()
				   fromBarButtonItem:self.navigationItem.rightBarButtonItem
								 run:^{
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
									   [[[TGAlertView alloc] initWithTitle:TGStr_Error_Group_Upgrade()
																	message:TGStr_Login_UnknownError()
																   delegate:nil
														  cancelButtonTitle:TGStr_Common_OK()
														  otherButtonTitles:nil] show];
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


- (void)beginTransferOwnershipToUser:(int64_t)userId name:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[TGGroupService canTransferOwnershipWithCompletion:^(TDCanTransferOwnershipResult *result, TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Group_OwnershipTransfer_Title() message:TGStr_Login_UnknownError() delegate:nil
				cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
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
			[[[TGAlertView alloc] initWithTitle:TGStr_Group_OwnershipTransfer_Title() message:TGStr_Login_UnknownError() delegate:nil
				cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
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

@end
