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

@implementation TGGroupMembersViewController (MemberChanges)

- (void)runDismiss:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService dismissAdministratorWithChatId:self.chatId userId:userId completion:^(TDError *error) {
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
							   [TGGroupService setMemberRestrictedWithChatId:strongSelf.chatId
																	  userId:userId
																 permissions:permissions
																  completion:^(TDError *error) {
										   TGGroupMembersViewController *innerSelf = weakSelf;
										   if (!innerSelf)
											   return;
										   NSString *failure = TGStr_GroupMembers_CouldNotLiftRestrictions();
										   [innerSelf finishWithSuccess:error == nil failureText:failure userId:userId];
									   }];
						   }];
}

- (void)runUnban:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGGroupService setMemberLeftWithChatId:self.chatId userId:userId completion:^(TDError *error) {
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
	[TGGroupService setMemberLeftWithChatId:self.chatId userId:userId completion:^(TDError *error) {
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
	[TGGroupService deleteMessagesFromMemberWithChatId:self.chatId userId:userId completion:^(TDError *error) {
		TGGroupMembersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishWithSuccess:error == nil
				  failureText:TGStr_GroupMembers_CouldNotDeleteMessages()
					   userId:userId];
	}];
}
@end
