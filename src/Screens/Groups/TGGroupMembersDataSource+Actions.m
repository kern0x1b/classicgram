#import "TGGroupMembersDataSource.h"
#import "TGGroupMembersDataSourceInternal.h"
#import "TGGroupMembersViewController.h"
#import "TGGroupMembersViewControllerInternal.h"
#import "TGMembersStatusText.h"
#import "TGOwnershipTransferWaitText.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGPopupMenu.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Groups.h"
#import "TGClient+Privacy.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGMemberRightsViewController.h"
#import "TGGroupAddMembersViewController.h"
#import "TGGroupPublicLinkViewController.h"
#import "TGPrivacyViewController.h"

@implementation TGGroupMembersDataSource (Actions)

#pragma mark - manage menu

- (BOOL)isSupergroup {
	return self.groupSupergroup != nil;
}

- (NSArray *)availableManageActions {
	if (!self.groupChat)
		return [NSArray array];

	NSMutableArray *actions = [NSMutableArray array];
	if ([self iMay:@"can_invite_users"])
		[actions addObject:@"addMembers"];
	if ([self isSupergroup] && [self iMay:@"can_restrict_members"])
		[actions addObject:@"defaultPermissions"];
	if ([self isSupergroup] && [self iMay:@"can_change_info"])
		[actions addObject:@"publicLink"];
	if (![self isSupergroup] && [self.myStatus isEqualToString:@"creator"])
		[actions addObject:@"upgrade"];
	return actions;
}

- (NSString *)titleForManageAction:(NSString *)action {
	if ([action isEqualToString:@"addMembers"])
		return TGStr_Group_Members_AddMembers();
	if ([action isEqualToString:@"defaultPermissions"])
		return TGStr_GroupInfo_Permissions();
	if ([action isEqualToString:@"publicLink"]) {
		NSString *current = self.groupSupergroup.usernames.editableUsername;
		return current.length
			? TGStr_Group_PublicLinkWithUsername(current)
			: TGStr_GroupInfo_PublicLink();
	}
	return TGStr_GroupInfo_ConvertToSupergroup();
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == actionSheet.cancelButtonIndex)
		return;
	if (buttonIndex < 0 || buttonIndex >= (NSInteger)self.manageActions.count)
		return;
	[self performManageAction:[self.manageActions objectAtIndex:(NSUInteger)buttonIndex]];
}

- (void)performManageAction:(NSString *)action {
	__weak typeof(self) weakSelf = self;
	UINavigationController *navigation = self.controller.navigationController;
	if ([action isEqualToString:@"addMembers"]) {
		TGGroupAddMembersViewController *picker =
			[[TGGroupAddMembersViewController alloc] initWithChatId:self.controller.chatId];
		picker.onAdded = ^{
			TGGroupMembersDataSource *strongSelf = weakSelf;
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
			initWithDefaultPermissionsOfChat:self.controller.chatId];
		[navigation pushViewController:editor animated:YES];
		return;
	}
	if ([action isEqualToString:@"publicLink"]) {
		TGGroupPublicLinkViewController *editor = [[TGGroupPublicLinkViewController alloc]
			initWithChatId:self.controller.chatId
				  username:self.groupSupergroup.usernames.editableUsername
				 isChannel:self.groupSupergroup.isChannel];
		editor.onChanged = ^{
			TGGroupMembersDataSource *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf loadGroupInfo];
		};
		[navigation pushViewController:editor animated:YES];
		return;
	}
	if ([action isEqualToString:@"upgrade"]) {
		[self confirm:TGStr_Group_UpgradeConfirmation()
					 ok:TGStr_Gift_Upgrade_Upgrade()
			destructive:YES run:^{
				TGGroupMembersDataSource *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf upgradeToSupergroupThen:nil];
			}];
		return;
	}
}

- (void)upgradeToSupergroupThen:(void (^)(void))then {
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[TGGroupService upgradeBasicGroupWithChatId:self.controller.chatId
							   completion:^(TDChat *chat, TDError *error) {
								   int64_t newChatId = chat.identifier;
								   TGGroupMembersDataSource *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (error) {
									   [[[TGAlertView alloc] initWithTitle:nil
																	message:TGStr_Login_UnknownError()
																   delegate:nil
														  cancelButtonTitle:TGStr_Common_OK()
														  otherButtonTitles:nil] show];
									   return;
								   }
								   strongSelf.controller.chatId = newChatId;
								   strongSelf.groupChat = nil;
								   strongSelf.groupBasicGroup = nil;
								   strongSelf.groupSupergroup = nil;
								   strongSelf.groupSupergroupFullInfo = nil;
								   if (strongSelf.controller.onChatUpgraded)
									   strongSelf.controller.onChatUpgraded(newChatId);
								   [TGGroupService groupInfoForChatId:newChatId completion:^(TDChat *chat, TDBasicGroup *basicGroup, __unused TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
									   TGGroupMembersDataSource *innerSelf = weakSelf;
									   if (!innerSelf)
										   return;
									   if (!error) {
										   innerSelf.groupChat = chat;
										   innerSelf.groupBasicGroup = basicGroup;
										   innerSelf.groupSupergroup = supergroup;
										   innerSelf.groupSupergroupFullInfo = supergroupFullInfo;
										   [innerSelf.controller refreshScreen];
									   }
									   [TGGroupService myMemberInGroup:newChatId completion:^(TDChatMember *member, TDError *error) {
										   TGGroupMembersDataSource *last = weakSelf;
										   if (!last)
											   return;
										   if (member)
											   last.myRights = TGGroupsAdministratorRightFlags(member.status);
										   if (member)
											   last.myStatus = TGGroupsStatusName(member.status);
										   [last reload];
										   if (then)
											   then();
									   }];
								   }];
							   }];
}

- (BOOL)iMay:(NSString *)right {
	if ([self.myStatus isEqualToString:@"creator"])
		return YES;
	if (![self.myRights isKindOfClass:NSDictionary.class])
		return NO;
	return [[self.myRights objectForKey:right] boolValue];
}

#pragma mark - member menu

- (void)presentMemberMenuForUserId:(int64_t)userId {
	NSDictionary *member = [self memberWithUserId:userId];
	if (!member)
		return;
	NSArray *actions = [self actionsForMember:member];
	if (actions.count == 0)
		return;

	[self.controller.view endEditing:YES];

	NSMutableArray *items = [NSMutableArray array];
	for (NSString *action in actions)
		[items addObject:[self menuItemForAction:action]];

	UIView *host = self.controller.navigationController.view;
	CGRect row = [self.controller rectForRowWithIdentifier:[self rowIdentifierForUserId:userId]];
	CGRect hostRow = [self.controller.tableView convertRect:row toView:host];
	CGPoint point = CGPointMake(CGRectGetMidX(hostRow), CGRectGetMidY(hostRow));
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:point inView:host
				  onChoice:^(NSInteger index, NSString *title) {
					  TGGroupMembersDataSource *strongSelf = weakSelf;
					  if (!strongSelf || index < 0 || index >= (NSInteger)actions.count)
						  return;
					  [strongSelf performAction:[actions objectAtIndex:(NSUInteger)index] onMember:member];
				  }];
}

- (NSDictionary *)menuItemForAction:(NSString *)action {
	if ([action isEqualToString:@"promote"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_GroupMembers_ActionPromoteToAdmin(), @"title",
			@"edit", @"icon", nil];
	if ([action isEqualToString:@"editRights"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_GroupInfo_ActionEditAdmin(), @"title",
			@"edit", @"icon", nil];
	if ([action isEqualToString:@"editRestrictions"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_GroupMembers_ActionEditRestrictions(), @"title",
			@"edit", @"icon", nil];
	if ([action isEqualToString:@"dismiss"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_Channel_Moderator_AccessLevelRevoke(), @"title",
			@"edit", @"icon", nil];
	if ([action isEqualToString:@"transferOwnership"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_GroupMembers_ActionTransferOwnership(), @"title",
			@"edit", @"icon",
			[NSNumber numberWithBool:YES], @"destructive", nil];
	if ([action isEqualToString:@"restrict"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_GroupInfo_ActionRestrict(), @"title", @"mute", @"icon", nil];
	if ([action isEqualToString:@"unrestrict"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_GroupMembers_ActionLiftRestrictions(), @"title",
			@"unmute", @"icon", nil];
	if ([action isEqualToString:@"unban"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_Channel_BanUser_Unban(), @"title", @"unmute", @"icon", nil];
	if ([action isEqualToString:@"ban"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_Conversation_ContextMenuBanFull(), @"title", @"delete", @"icon",
			[NSNumber numberWithBool:YES], @"destructive", nil];
	if ([action isEqualToString:@"deleteMessages"])
		return [NSDictionary dictionaryWithObjectsAndKeys:
				TGStr_Chat_AdminActionSheet_DeleteAllMessages(), @"title",
			@"delete", @"icon",
			[NSNumber numberWithBool:YES], @"destructive", nil];
	return [NSDictionary dictionaryWithObjectsAndKeys:
			TGStr_GroupMembers_ActionRemoveFromGroup(), @"title",
		@"delete", @"icon",
		[NSNumber numberWithBool:YES], @"destructive", nil];
}

- (NSArray *)actionsForMember:(NSDictionary *)member {
	NSString *status = TGMembersString(member, @"status");
	BOOL canEdit = [[member objectForKey:@"canBeEdited"] boolValue];
	BOOL isOwner = [[member objectForKey:@"isOwner"] boolValue];
	int64_t userId = TGMembersUserId(member);

	if ([[member objectForKey:@"isChat"] boolValue])
		return [NSArray array];
	if (isOwner || [status isEqualToString:@"creator"])
		return [NSArray array];
	if (userId == 0)
		return [NSArray array];

	NSMutableArray *actions = [NSMutableArray array];
	BOOL mayRestrict = [self iMay:@"can_restrict_members"];
	BOOL mayPromote = [self iMay:@"can_promote_members"];
	BOOL mayDelete = [self iMay:@"can_delete_messages"];

	if ([status isEqualToString:@"banned"]) {
		if (mayRestrict)
			[actions addObject:@"unban"];
		if (mayDelete)
			[actions addObject:@"deleteMessages"];
		return actions;
	}

	if ([status isEqualToString:@"restricted"]) {
		if (mayRestrict) {
			[actions addObject:@"editRestrictions"];
			[actions addObject:@"unrestrict"];
			[actions addObject:@"ban"];
		}
		return actions;
	}

	if ([status isEqualToString:@"administrator"]) {
		if (canEdit && mayPromote) {
			[actions addObject:@"editRights"];
			[actions addObject:@"dismiss"];
		}
		if ([self.myStatus isEqualToString:@"creator"])
			[actions addObject:@"transferOwnership"];
		if (mayRestrict && canEdit)
			[actions addObject:@"remove"];
		return actions;
	}

	if (mayPromote)
		[actions addObject:@"promote"];
	if (mayRestrict) {
		[actions addObject:@"restrict"];
		[actions addObject:@"ban"];
		[actions addObject:@"remove"];
	}
	return actions;
}

- (BOOL)actionNeedsSupergroup:(NSString *)action {
	if (!self.groupChat || [self isSupergroup])
		return NO;
	return [action isEqualToString:@"restrict"] || [action isEqualToString:@"editRestrictions"] || [action isEqualToString:@"unrestrict"];
}

- (void)openRightsEditorForUser:(int64_t)userId name:(NSString *)name
					restricting:(BOOL)restricting {
	TGMemberRightsViewController *editor = [[TGMemberRightsViewController alloc]
		initWithChatId:self.controller.chatId
				userId:userId
				  name:name
		   restricting:restricting];
	editor.basicGroupAdmin = !restricting && ![self isSupergroup];
	__weak typeof(self) weakSelf = self;
	editor.onSaved = ^{
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshRowForUser:userId];
		[strongSelf loadGroupInfo];
	};
	if (!restricting && [self.myStatus isEqualToString:@"creator"]) {
		editor.canTransferOwnership = YES;
		editor.onTransferOwnership = ^{
			TGGroupMembersDataSource *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf.controller.navigationController popToViewController:strongSelf.controller animated:YES];
			[strongSelf beginTransferOwnershipToUser:userId name:name];
		};
	}
	[self.controller.navigationController pushViewController:editor animated:YES];
}

- (void)openBanScreenForUser:(int64_t)userId name:(NSString *)name {
	TGMemberRightsViewController *editor = [[TGMemberRightsViewController alloc]
		initForBanningWithChatId:self.controller.chatId
						  userId:userId
							name:name];
	__weak typeof(self) weakSelf = self;
	editor.onSaved = ^{
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshRowForUser:userId];
		[strongSelf loadGroupInfo];
	};
	[self.controller.navigationController pushViewController:editor animated:YES];
}

- (void)performAction:(NSString *)action onMember:(NSDictionary *)member {
	int64_t userId = TGMembersUserId(member);
	NSString *name = TGMembersString(member, @"name");
	if (!name.length)
		name = TGStr_GroupMembers_FallbackName();
	__weak typeof(self) weakSelf = self;

	if ([self actionNeedsSupergroup:action]) {
		if (![self.myStatus isEqualToString:@"creator"]) {
			[[[TGAlertView alloc] initWithTitle:nil
										message:TGStr_GroupMembers_RequiresSupergroupUpgrade()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		[self confirm:TGStr_Group_UpgradeConfirmation()
					 ok:TGStr_Gift_Upgrade_Upgrade()
			destructive:YES run:^{
				TGGroupMembersDataSource *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf upgradeToSupergroupThen:^{
					TGGroupMembersDataSource *innerSelf = weakSelf;
					if (!innerSelf)
						return;
					[innerSelf performAction:action onMember:member];
				}];
			}];
		return;
	}

	if ([action isEqualToString:@"promote"] || [action isEqualToString:@"editRights"]) {
		[self openRightsEditorForUser:userId name:name restricting:NO];
		return;
	}
	if ([action isEqualToString:@"editRestrictions"]) {
		[self openRightsEditorForUser:userId name:name restricting:YES];
		return;
	}
	if ([action isEqualToString:@"dismiss"]) {
		[self confirm:TGStr_GroupMembers_ConfirmDismissAdmin(name)
					 ok:TGStr_Channel_Management_DismissAdmin()
			destructive:NO run:^{
				TGGroupMembersDataSource *strongSelf = weakSelf;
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
		[self confirm:TGStr_GroupMembers_ConfirmDeleteMessages(name)
					 ok:TGStr_Common_Delete()
			destructive:YES run:^{
				TGGroupMembersDataSource *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf runDeleteMessages:userId];
			}];
		return;
	}

	[self confirm:TGStr_GroupMembers_ConfirmRemove(name)
				 ok:TGStr_Appearance_RemoveTheme()
		destructive:YES run:^{
			TGGroupMembersDataSource *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf runRemove:userId];
		}];
}

#pragma mark - confirmations

- (void)confirm:(NSString *)message ok:(NSString *)ok destructive:(BOOL)destructive
			run:(void (^)(void))run {
	[self confirmWithTitle:nil message:message ok:ok destructive:destructive run:run];
}

- (void)confirmWithTitle:(NSString *)title
				 message:(NSString *)message
					  ok:(NSString *)ok
			 destructive:(BOOL)destructive
					 run:(void (^)(void))run {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:title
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
			  TGGroupMembersDataSource *strongSelf = weakSelf;
			  if (!okPressed || !strongSelf)
				  return;
			  [strongSelf.controller.navigationController pushViewController:[[TGTwoStepViewController alloc] init]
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
	[TGGroupService setMemberStatusWithChatId:self.controller.chatId
								 memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								   status:[[TDChatMemberStatusMember alloc] initWithMemberUntilDate:0]
							   completion:^(TDOk *result, TDError *error) {
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotDismissAdministrator()
					   userId:userId];
	}];
}

- (void)runUnrestrict:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService defaultPermissionsInGroup:self.controller.chatId
						   completion:^(TDChatPermissions *permissions, TDError *error) {
							   TGGroupMembersDataSource *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   if (error) {
								   [strongSelf finishWithSuccess:NO failureText:TGStr_GroupMembers_CouldNotLiftRestrictions() userId:userId];
								   return;
							   }
							   TDChatPermissions *allowed = permissions;
							   [TGGroupService setMemberStatusWithChatId:strongSelf.controller.chatId
																memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
																  status:[[TDChatMemberStatusRestricted alloc] initWithIsMember:YES restrictedUntilDate:0 permissions:allowed]
															  completion:^(TDOk *result, TDError *error) {
										   TGGroupMembersDataSource *innerSelf = weakSelf;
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
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Login_UnknownError() delegate:nil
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
			[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Login_UnknownError() delegate:nil
				cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		NSString *group = strongSelf.groupChat.title;
		NSString *description = TGStr_Group_OwnershipTransfer_DescriptionInfo(group, name);
		[strongSelf confirmWithTitle:TGStr_Group_OwnershipTransfer_Title()
					 message:description
						  ok:TGStr_Channel_OwnershipTransfer_ChangeOwner()
				 destructive:YES
						 run:^{
							 TGGroupMembersDataSource *innerSelf = weakSelf;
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
	[TGGroupService transferOwnershipWithChatId:self.controller.chatId
										 userId:userId
									   password:password
									 completion:^(TDOk *result, TDError *error) {
							  TGGroupMembersDataSource *strongSelf = weakSelf;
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
							  strongSelf.myStatus = @"administrator";
							  [strongSelf loadGroupInfo];
							  [strongSelf reload];
						  }];
}

- (void)runUnban:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService setMemberStatusWithChatId:self.controller.chatId
								 memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								   status:[[TDChatMemberStatusLeft alloc] init]
							   completion:^(TDOk *result, TDError *error) {
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotLiftThisBan()
					   userId:userId];
	}];
}

- (void)runRemove:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService setMemberStatusWithChatId:self.controller.chatId
								 memberId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								   status:[[TDChatMemberStatusLeft alloc] init]
							   completion:^(TDOk *result, TDError *error) {
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotRemoveThisMember()
					   userId:userId];
	}];
}

- (void)runDeleteMessages:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService deleteMessagesBySenderWithChatId:self.controller.chatId
								   senderId:[[TDMessageSenderUser alloc] initWithUserId:userId]
								 completion:^(TDOk *result, TDError *error) {
		TGGroupMembersDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotDeleteMessages()
					   userId:userId];
	}];
}

@end
