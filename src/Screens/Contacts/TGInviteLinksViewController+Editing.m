#import "TGInviteLinksViewController.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInviteLinkService.h"
#import "TGInviteLinkSubscriptionGuard.h"
#import "TGActionSheet.h"
#import "TGDatePickerSheet.h"
#import "TGInviteLinksFields.h"
#import "TGAlertView.h"
#import "TGStringTruncation.h"
#import "TDLib.h"

static const NSInteger kInviteRenameAlertTag = 7812;
static const NSInteger kInviteUsesAlertTag = 7814;
static const NSTimeInterval kInviteLinkMaxExpiryTimestamp = 2145916800.0;

static NSDate *TGInviteLinkMaxExpiryDate(void) {
	return [NSDate dateWithTimeIntervalSince1970:kInviteLinkMaxExpiryTimestamp];
}

static NSInteger TGInviteLinkExpiryTimestamp(NSDate *date) {
	NSTimeInterval seconds = [date timeIntervalSince1970];
	if (seconds > kInviteLinkMaxExpiryTimestamp)
		seconds = kInviteLinkMaxExpiryTimestamp;
	return (NSInteger)seconds;
}

@implementation TGInviteLinksViewController (Editing)

#pragma mark - editing a link

- (NSArray *)editSheetActionsForLink:(TDChatInviteLink *)link {
	BOOL requiresApproval = link.createsJoinRequest;
	BOOL isSubscription = TGInviteLinkIsSubscriptionLink(link);
	NSMutableArray *actions = [NSMutableArray array];
	TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_VoiceChat_ChangeName() action:@"name"];
	[actions addObject:sheetAction];
	if (!isSubscription) {
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_InviteLink_Create_TimeLimitExpiryDate() action:@"expiry"];
		[actions addObject:sheetAction];
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_InviteLink_Create_TimeLimitExpiryDateNever() action:@"never"];
		[actions addObject:sheetAction];
		if (!requiresApproval) {
			sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_InviteLink_Create_UsersLimitNumberOfUsers() action:@"uses"];
			[actions addObject:sheetAction];
			sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_InviteLink_Create_UsersLimitNoLimit() action:@"nolimit"];
			[actions addObject:sheetAction];
		}
		NSString *approvalTitle = requiresApproval ? TGStr_InviteLink_RequireAdminApprovalToJoin() : TGStr_InviteLink_Create_RequestApproval();
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:approvalTitle action:@"toggleapproval"];
		[actions addObject:sheetAction];
	}
	sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel];
	[actions addObject:sheetAction];
	return actions;
}

- (void)applyEditAction:(NSString *)action toLink:(TDChatInviteLink *)editing {
	NSInteger expires = editing.expirationDate;
	NSInteger limit = editing.memberLimit;
	BOOL requiresApproval = editing.createsJoinRequest;
	if ([action isEqualToString:@"never"])
		expires = 0;
	else if ([action isEqualToString:@"nolimit"])
		limit = 0;
	else if ([action isEqualToString:@"toggleapproval"])
		requiresApproval = !requiresApproval;

	[self applyEditToLink:editing
					 name:[self nameOfLink:editing]
		   expirationDate:expires
			  memberLimit:limit
		 requiresApproval:requiresApproval];
}

- (void)showEditSheetForLink:(TDChatInviteLink *)link {
	NSString *url = link.inviteLink;
	if (!url.length)
		return;
	self.editingLink = link;

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:[self titleForLink:link]
			  actions:[self editSheetActionsForLink:link]
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  TDChatInviteLink *editing = strongSelf.editingLink;
			  if (!editing || [action isEqualToString:@"cancel"]) {
				  strongSelf.editingLink = nil;
				  return;
			  }
			  if ([action isEqualToString:@"name"]) {
				  [strongSelf askNameForLink:editing];
				  return;
			  }
			  if ([action isEqualToString:@"expiry"]) {
				  [strongSelf presentExpiryPickerForLink:editing];
				  return;
			  }
			  if ([action isEqualToString:@"uses"]) {
				  [strongSelf askUsesForLink:editing];
				  return;
			  }
			  strongSelf.editingLink = nil;
			  [strongSelf applyEditAction:action toLink:editing];
		  }
			   target:self];

	self.currentActionSheet = sheet;
	dispatch_async(dispatch_get_main_queue(), ^{
		[sheet tg_showFromRect:[self rectForLinkRow:link revoked:NO] inView:self.tableView];
	});
}

- (NSString *)nameOfLink:(TDChatInviteLink *)link {
	return link.name;
}

- (void)askUsesForLink:(TDChatInviteLink *)link {
	self.editingLink = link;
	NSInteger limit = link.memberLimit;
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_InviteLink_Create_UsersLimit()
				  message:TGStr_InviteLink_Create_UsersLimitInfo()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	alert.tag = kInviteUsesAlertTag;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		UITextField *field = [alert textFieldAtIndex:0];
		field.keyboardType = UIKeyboardTypeNumberPad;
		field.placeholder = TGStr_InviteLink_Create_UsersLimitNumberOfUsers();
		if (limit > 0)
			field.text = [NSString stringWithFormat:@"%d", (int)limit];
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		[alert show];
	});
}

- (void)presentExpiryPickerForLink:(TDChatInviteLink *)link {
	self.editingLink = link;
	self.createSheet = nil;

	TGDatePickerSheet *sheet = [[TGDatePickerSheet alloc] initWithDatePickerMode:UIDatePickerModeDateAndTime];
	sheet.minuteInterval = 5;
	sheet.minimumDate = [NSDate dateWithTimeIntervalSinceNow:60];
	sheet.maximumDate = TGInviteLinkMaxExpiryDate();
	NSInteger existing = link.expirationDate;
	sheet.date = existing > 0
		? [NSDate dateWithTimeIntervalSince1970:existing]
		: [NSDate dateWithTimeIntervalSinceNow:60 * 60 * 24];
	__weak typeof(self) weakSelf = self;
	sheet.completion = ^(TGDatePickerSheet *picked, TGDatePickerSheetAction action) {
		TGInviteLinksViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.editingLink = nil;
		if (action != TGDatePickerSheetActionDone || !picked.date)
			return;
		if (!link) {
			[strongSelf createLinkExpiring:TGInviteLinkExpiryTimestamp(picked.date)
									 limit:0
						  requiresApproval:NO];
			return;
		}
		[strongSelf applyEditToLink:link
							   name:[strongSelf nameOfLink:link]
					 expirationDate:TGInviteLinkExpiryTimestamp(picked.date)
						memberLimit:link.memberLimit
				   requiresApproval:link.createsJoinRequest];
	};
	if (link)
		[sheet showFromRect:[self rectForLinkRow:link revoked:NO] inView:self.tableView];
	else
		[sheet showFromBarButtonItem:self.navigationItem.rightBarButtonItem inView:self.view];
}

- (CGRect)rectForLinkRow:(TDChatInviteLink *)link revoked:(BOOL)revoked {
	return [self rectForRowInSection:(revoked ? @"revoked" : @"links") key:TGInviteLinksLinkKey(link)];
}

- (CGRect)rectForRowInSection:(NSString *)section key:(NSString *)key {
	return [self rectForRowWithIdentifier:[NSString stringWithFormat:@"%@_%@", section, key]];
}

- (void)askNameForLink:(TDChatInviteLink *)link {
	self.editingLink = link;
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_InviteLink_Create_LinkNameTitle()
				  message:TGStr_InviteLink_Create_LinkNameInfo()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	alert.tag = kInviteRenameAlertTag;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].text = [self nameOfLink:link];
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		[alert show];
	});
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kInviteSubscriptionPriceAlertTag) {
		if (buttonIndex == alertView.cancelButtonIndex)
			return;
		if (![alertView respondsToSelector:@selector(textFieldAtIndex:)])
			return;
		int64_t starCount = [[alertView textFieldAtIndex:0].text longLongValue];
		[self createSubscriptionLinkWithStarCount:starCount];
		return;
	}

	if (alertView.tag == kInviteUsesAlertTag) {
		TDChatInviteLink *link = self.editingLink;
		self.editingLink = nil;
		if (buttonIndex == alertView.cancelButtonIndex)
			return;
		if (![alertView respondsToSelector:@selector(textFieldAtIndex:)])
			return;
		NSInteger uses = [[alertView textFieldAtIndex:0].text integerValue];
		if (uses < 0)
			uses = 0;
		if (!link) {
			[self createLinkExpiring:0 limit:uses requiresApproval:NO];
			return;
		}
		[self applyEditToLink:link
						 name:[self nameOfLink:link]
			   expirationDate:link.expirationDate
				  memberLimit:uses
			 requiresApproval:link.createsJoinRequest];
		return;
	}

	if (alertView.tag != kInviteRenameAlertTag)
		return;
	TDChatInviteLink *link = self.editingLink;
	self.editingLink = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !link)
		return;
	if (![alertView respondsToSelector:@selector(textFieldAtIndex:)])
		return;

	NSString *name = [[alertView textFieldAtIndex:0].text
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!name)
		name = @"";
	if (name.length > 32)
		name = TGSafeSubstringToIndex(name, 32);

	if (TGInviteLinkIsSubscriptionLink(link)) {
		[self applySubscriptionRenameToLink:link name:name];
		return;
	}
	[self applyEditToLink:link
					 name:name ?: @""
		   expirationDate:link.expirationDate
			  memberLimit:link.memberLimit
		 requiresApproval:link.createsJoinRequest];
}

- (void)applySubscriptionRenameToLink:(TDChatInviteLink *)link name:(NSString *)name {
	NSString *url = link.inviteLink;
	if (!url.length || self.busy)
		return;
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGInviteLinkService editSubscriptionInviteLink:url inChat:self.chatId name:name ?: @""
										 completion:^(TDChatInviteLink *updated, TDError *error) {
											 __strong typeof(weakSelf) strongSelf = weakSelf;
											 strongSelf.busy = NO;
											 if (error) {
												 [strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotUpdateLink() message:TGStr_InviteLink_CouldNotBeChanged()];
												 return;
											 }
											 [strongSelf reload];
										 }];
}

- (void)applyEditToLink:(TDChatInviteLink *)link
				   name:(NSString *)name
		 expirationDate:(NSInteger)expirationDate
			memberLimit:(NSInteger)memberLimit
	   requiresApproval:(BOOL)requiresApproval {
	NSString *url = link.inviteLink;
	if (!url.length)
		return;
	if (self.busy)
		return;
	self.busy = YES;

	if (requiresApproval)
		memberLimit = 0;

	__weak typeof(self) weakSelf = self;
	[TGInviteLinkService editInviteLink:url
								 inChat:self.chatId
								   name:name
						 expirationDate:expirationDate
							memberLimit:memberLimit
					   requiresApproval:requiresApproval
							 completion:^(TDChatInviteLink *updated, TDError *error) {
								 __strong typeof(weakSelf) strongSelf = weakSelf;
								 strongSelf.busy = NO;
								 if (error) {
									 [strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotUpdateLink() message:TGStr_InviteLink_CouldNotBeChanged()];
									 return;
								 }
								 [strongSelf reload];
							 }];
}

@end
