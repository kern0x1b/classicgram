#import "TGInviteLinksViewController.h"
#import "TGChatManagementService.h"
#import "TGQRCodeViewController.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGInviteLinksFields.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInviteLinkService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGForwardPicker.h"
#import "TGSnackbar.h"
#import "TDLib.h"
#import "TGClient+ChatState.h"
#import "TGContactsService.h"
#import "UIViewController+TGListPopover.h"

@implementation TGInviteLinksViewController (LinkActions)

#pragma mark - link actions

- (void)copyLink:(NSString *)link {
	if (!link.length)
		return;
	[[UIPasteboard generalPasteboard] setString:link];
}

- (void)shareLink:(NSString *)link anchor:(CGRect)anchor {
	if (!link.length)
		return;
	TGForwardPicker *picker = [[TGForwardPicker alloc] init];
	__weak typeof(self) weakSelf = self;
	NSString *text = link;
	picker.onPicked = ^(NSArray *chatIds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		__block BOOL reported = NO;
		for (NSNumber *chatId in chatIds) {
			if ([chatId longLongValue] == 0)
				continue;
			[TGInviteLinkService sendInviteLinkText:text
											 toChat:[chatId longLongValue]
										 completion:^(BOOL ok) {
				__strong typeof(weakSelf) innerSelf = weakSelf;
				if (!innerSelf || ok || reported)
					return;
				reported = YES;
				[[[TGAlertView alloc] initWithTitle:TGStr_Contacts_Error_CouldNotSendLink()
											 message:nil
										   delegate:nil
								  cancelButtonTitle:TGStr_Common_OK()
								  otherButtonTitles:nil] show];
			}];
		}
		[strongSelf tg_dismissListControllerAnimated:YES completion:nil];
	};
	UINavigationController *navigation =
		[[UINavigationController alloc] initWithRootViewController:picker];
	[self tg_presentListController:navigation fromRect:anchor inView:self.tableView];
}

- (void)showSheetForPrimaryLink {
	NSString *link = self.primaryLink;
	if (!link.length)
		return;

	NSMutableArray *actions = [NSMutableArray array];
	TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_GroupInfo_InviteLink_CopyLink() action:@"copy"];
	[actions addObject:sheetAction];
	sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_GroupInfo_InviteLink_ShareLink() action:@"share"];
	[actions addObject:sheetAction];
	sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_PeerInfo_QRCode_Title() action:@"qr"];
	[actions addObject:sheetAction];
	if (self.canManage) {
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_GroupInfo_InviteLink_RevokeLink() action:@"revoke" type:TGActionSheetActionTypeDestructive];
		[actions addObject:sheetAction];
	}
	sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel];
	[actions addObject:sheetAction];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:[self shortLink:link]
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  if ([action isEqualToString:@"copy"])
				  [strongSelf copyLink:link];
			  else if ([action isEqualToString:@"share"])
				  [strongSelf shareLink:link anchor:strongSelf.sheetAnchorRect];
			  else if ([action isEqualToString:@"qr"])
				  [strongSelf showQRCodeForLink:link expiresAt:0];
			  else if ([action isEqualToString:@"revoke"])
				  [strongSelf replacePrimaryLink];
		  }
			   target:self];
	self.currentActionSheet = sheet;
	self.sheetAnchorRect = [self rectForRowInSection:@"primary" key:@"action:primary"];
	[self.currentActionSheet tg_showFromRect:self.sheetAnchorRect inView:self.tableView];
}

- (void)showSheetForLink:(TDChatInviteLink *)link revoked:(BOOL)revoked {
	if (!link)
		return;
	NSString *url = link.inviteLink;
	self.pendingLink = link;

	NSMutableArray *actions = [NSMutableArray array];
	TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_GroupInfo_InviteLink_CopyLink() action:@"copy"];
	[actions addObject:sheetAction];
	if (!revoked) {
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_GroupInfo_InviteLink_ShareLink() action:@"share"];
		[actions addObject:sheetAction];
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_PeerInfo_QRCode_Title() action:@"qr"];
		[actions addObject:sheetAction];
	}
	if (!revoked && self.canManage) {
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_InviteLink_Create_EditTitle() action:@"edit"];
		[actions addObject:sheetAction];
	}
	if (self.canManage) {
		NSString *revokeTitle = revoked ? TGStr_Business_Links_DeleteItemConfirmationAction() : TGStr_GroupInfo_InviteLink_RevokeLink();
		NSString *revokeAction = revoked ? @"delete" : @"revoke";
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:revokeTitle action:revokeAction type:TGActionSheetActionTypeDestructive];
		[actions addObject:sheetAction];
	}
	sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel];
	[actions addObject:sheetAction];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:[self shortLink:url]
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  TDChatInviteLink *pending = strongSelf.pendingLink;
			  strongSelf.pendingLink = nil;
			  if ([action isEqualToString:@"copy"])
				  [strongSelf copyLink:url];
			  else if ([action isEqualToString:@"share"])
				  [strongSelf shareLink:url anchor:strongSelf.sheetAnchorRect];
			  else if ([action isEqualToString:@"qr"])
				  [strongSelf showQRCodeForLink:url
									  expiresAt:pending.expirationDate];
			  else if ([action isEqualToString:@"edit"])
				  [strongSelf showEditSheetForLink:pending];
			  else if ([action isEqualToString:@"revoke"])
				  [strongSelf revokeLink:pending];
			  else if ([action isEqualToString:@"delete"])
				  [strongSelf deleteRevokedLink:pending];
		  }
			   target:self];
	self.currentActionSheet = sheet;
	self.sheetAnchorRect = [self rectForLinkRow:link revoked:revoked];
	[self.currentActionSheet tg_showFromRect:self.sheetAnchorRect inView:self.tableView];
}

- (void)failedWithTitle:(NSString *)title message:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:title message:message cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (void)replacePrimaryLink {
	if (self.busy)
		return;
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	void (^done)(TDChatInviteLink *, TDError *) = ^(TDChatInviteLink *link, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotRevokeLink() message:TGStr_InviteLink_CouldNotBeRevoked()];
			return;
		}
		[strongSelf reload];
	};
	[TGChatManagementService replacePrimaryInviteLinkForChat:self.chatId completion:done];
}

- (void)revokeLink:(TDChatInviteLink *)link {
	NSString *url = link.inviteLink;
	if (!url.length)
		return;
	if (self.busy)
		return;
	self.busy = YES;

	__weak typeof(self) weakSelf = self;
	[TGChatManagementService revokeInviteLink:url inChat:self.chatId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotRevokeLink() message:TGStr_InviteLink_CouldNotBeRevoked()];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)deleteRevokedLink:(TDChatInviteLink *)link {
	NSString *url = link.inviteLink;
	if (!url.length)
		return;
	if (self.busy)
		return;
	self.busy = YES;

	__weak typeof(self) weakSelf = self;
	[TGChatManagementService deleteRevokedInviteLink:url inChat:self.chatId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotDeleteLink() message:TGStr_InviteLink_CouldNotBeDeleted()];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)confirmDeleteAllRevoked {
	if (!self.revokedLinks.count)
		return;

	TGActionSheetAction *deleteAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_InviteLink_DeleteAllRevokedLinks() action:@"deleteAll" type:TGActionSheetActionTypeDestructive];
	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel];
	NSArray *actions = [NSArray arrayWithObjects:deleteAction, cancelAction, nil];

	__weak typeof(self) weakSelf = self;
	void (^deleted)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotDeleteRevokedLinks() message:TGStr_InviteLink_RevokedLinksCouldNotBeDeleted()];
			return;
		}
		[strongSelf reload];
	};
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  if (![action isEqualToString:@"deleteAll"])
				  return;
			  if (strongSelf.busy)
				  return;
			  strongSelf.busy = YES;
			  [TGChatManagementService deleteAllRevokedInviteLinksInChat:strongSelf.chatId completion:deleted];
		  }
			   target:self];
	self.currentActionSheet = sheet;
	[self.currentActionSheet tg_showFromRect:[self rectForRowInSection:@"revoked" key:@"action:deleteAllRevoked"] inView:self.tableView];
}

#pragma mark - join requests

- (void)showSheetForRequest:(TDChatJoinRequest *)request {
	if (!request || !self.canManage)
		return;
	self.pendingRequest = request;

	NSString *name = [TGContactsService nameForUserId:request.userId];

	TGActionSheetAction *approveAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_InviteLink_RequestApprove() action:@"approve"];
	TGActionSheetAction *declineAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Call_Decline() action:@"decline" type:TGActionSheetActionTypeDestructive];
	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel];
	NSArray *actions = [NSArray arrayWithObjects:approveAction, declineAction, cancelAction, nil];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:name.length ? name : nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  TDChatJoinRequest *pending = strongSelf.pendingRequest;
			  strongSelf.pendingRequest = nil;
			  if ([action isEqualToString:@"approve"])
				  [strongSelf processRequest:pending approve:YES];
			  else if ([action isEqualToString:@"decline"])
				  [strongSelf processRequest:pending approve:NO];
		  }
			   target:self];
	self.currentActionSheet = sheet;
	[self.currentActionSheet tg_showFromRect:[self rectForRowInSection:@"requests" key:TGInviteLinksRequestKey(request)] inView:self.tableView];
}

- (void)processRequest:(TDChatJoinRequest *)request approve:(BOOL)approve {
	int64_t userId = request.userId;
	if (!userId)
		return;

	NSMutableArray *remaining = [NSMutableArray arrayWithArray:self.requests ?: [NSArray array]];
	[remaining removeObject:request];
	self.requests = remaining;
	if (self.requestTotal > 0)
		self.requestTotal -= 1;
	[self refreshModels];

	__weak typeof(self) weakSelf = self;
	void (^processed)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (error)
			[strongSelf failedWithTitle:TGStr_Contacts_Error_CouldNotProcessRequest() message:TGStr_InviteLink_RequestCouldNotBeProcessed()];
		[strongSelf reload];
	};
	[TGChatManagementService processJoinRequestFromUser:userId inChat:self.chatId approve:approve completion:processed];
}

- (void)showQRCodeForLink:(NSString *)link expiresAt:(long long)expiresAt {
	if (!link.length)
		return;
	NSTimeInterval left = expiresAt > 0
		? (NSTimeInterval)expiresAt - [[NSDate date] timeIntervalSince1970]
		: 0;
	TGQRCodeViewController *code = [[TGQRCodeViewController alloc]
		initWithLink:link
			 caption:TGStr_InviteLink_QRCodeCaption()
		   expiresIn:(NSInteger)MAX((NSTimeInterval)0, left)
		 refreshLink:nil];
	[self.navigationController pushViewController:code animated:YES];
}

@end
