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

@implementation TGGroupMembersViewController (Alerts)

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


@end
