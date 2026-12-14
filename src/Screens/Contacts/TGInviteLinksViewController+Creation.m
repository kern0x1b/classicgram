#import "TGInviteLinksViewController.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInviteLinkService.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGAlertView.h"

@implementation TGInviteLinksViewController (Creation)

#pragma mark - creating a link

- (void)createLink {
	if (!self.canManage)
		return;

	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_InviteLink_Create_Title()
					  delegate:self
				   otherTitles:@[ TGStr_InviteLink_PermanentLink(),
					   TGStr_InviteLink_Create_TimeLimitExpiryDate(),
					   TGStr_InviteLink_Create_UsersLimitNumberOfUsers(),
					   TGStr_InviteLink_Create_RequestApproval(),
					   TGStr_InviteLink_Create_Fee() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	self.createSheet = sheet;

	UIBarButtonItem *item = self.navigationItem.rightBarButtonItem;
	if (item && UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad)
		[sheet showFromBarButtonItem:item animated:YES];
	else
		[sheet showInView:[self sheetHostView]];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (sheet != self.createSheet)
		return;
	self.createSheet = nil;
	if (index < 0 || index == sheet.cancelButtonIndex)
		return;

	if (index == 1) {
		[self presentExpiryPickerForLink:nil];
		return;
	}
	if (index == 2) {
		[self askUsesForLink:nil];
		return;
	}
	if (index == 3) {
		[self createLinkExpiring:0 limit:0 requiresApproval:YES];
		return;
	}
	if (index == 4) {
		[self askSubscriptionPrice];
		return;
	}

	[self createLinkExpiring:0 limit:0 requiresApproval:NO];
}

- (void)askSubscriptionPrice {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_InviteLink_Create_Fee()
				  message:TGStr_InviteLink_Create_FeeInfo()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Create(), nil];
	alert.tag = kInviteSubscriptionPriceAlertTag;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypeNumberPad;
		[alert textFieldAtIndex:0].placeholder = TGStr_InviteLink_Create_Subscription_Placeholder();
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		[alert show];
	});
}

- (void)createSubscriptionLinkWithStarCount:(int64_t)starCount {
	if (self.busy)
		return;
	if (starCount <= 0) {
		[self failedWithTitle:TGStr_Contacts_Error_InvalidAmount() message:TGStr_InviteLink_Create_Subscription_InvalidAmount()];
		return;
	}
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	void (^created)(TDChatInviteLink *, TDError *) = ^(TDChatInviteLink *link, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotCreateSubscription() message:TGStr_InviteLink_SubscriptionCouldNotBeCreated()];
			return;
		}
		[strongSelf reload];
	};
	[TGInviteLinkService createSubscriptionInviteLinkForChat:self.chatId name:@"" starCount:starCount completion:created];
}

- (void)createLinkExpiring:(NSInteger)expirationDate limit:(NSInteger)memberLimit
		  requiresApproval:(BOOL)requiresApproval {
	if (self.busy)
		return;
	self.busy = YES;
	NSInteger limit = requiresApproval ? 0 : memberLimit;

	__weak typeof(self) weakSelf = self;
	[TGInviteLinkService createInviteLinkForChat:self.chatId
											name:@""
								  expirationDate:expirationDate
									 memberLimit:limit
								requiresApproval:requiresApproval
									  completion:^(TDChatInviteLink *link, TDError *error) {
										  __strong typeof(weakSelf) strongSelf = weakSelf;
										  strongSelf.busy = NO;
										  if (error) {
											  [strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotCreateLink() message:TGStr_InviteLink_CouldNotBeCreated()];
											  return;
										  }
										  [strongSelf reload];
									  }];
}

@end
