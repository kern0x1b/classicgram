#import "TGActionSheet.h"
#import "TGSettingsErrorAlert.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGFolderSupport.h"
#import "TGFolderLinksNotice.h"
#import "TGFriendlyError.h"
#import "TGFolderEditorInternal.h"
#import "TGFolderService.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"

static const NSInteger kLinkSheetTag = 201;
static const NSInteger kRenameLinkAlertTag = 202;

@implementation TGFolderEditorViewController (InviteLinks)

#pragma mark - invite links

- (void)loadInviteLinks {
	if (!self.folderId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFolderService inviteLinksForFolder:self.folderId completion:^(NSArray<TDChatFolderInviteLink *> *links, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *notice = TGFolderLinksNoticeText(error != nil, strongSelf.inviteLinks.count);
		if (notice.length) {
			TGSettingsShowErrorAlert(TGStr_Settings_Error_LinksTitle(), notice);
			[strongSelf refreshScreen];
			return;
		}
		if (error)
			return;
		strongSelf.inviteLinks = [links mutableCopy];
		[strongSelf refreshScreen];
	}];
}

- (void)showNoChatsSelectedAlert {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_FolderLinkScreen_ChatCountHeaderUnavailable()
				  message:TGStr_FolderLinkScreen_TitleDescriptionUnavailable()
		cancelButtonTitle:TGStr_Common_OK()
			okButtonTitle:nil
		  completionBlock:nil];
	[alert show];
}

- (void)showInviteLinkFiltersUnsupportedAlert {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_FolderLinkScreen_Title()
				  message:TGStr_ChatListFilter_CreateLinkFiltersUnsupported()
		cancelButtonTitle:TGStr_Common_OK()
			okButtonTitle:nil
		  completionBlock:nil];
	[alert show];
}

- (void)createInviteLink {
	if (!self.folderId)
		return;
	if ([self draftHasExcludeOrFilterSet]) {
		[self showInviteLinkFiltersUnsupportedAlert];
		return;
	}
	[self.view endEditing:YES];
	__weak typeof(self) weakSelf = self;
	[TGFolderService shareableChatsInFolder:self.folderId completion:^(NSArray *chats, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGFolderSupport showFolderErrorAlert:error];
			return;
		}
		NSArray *rows = [chats isKindOfClass:[NSArray class]] ? chats : @[];
		NSMutableArray *chatIds = [NSMutableArray array];
		for (NSDictionary *row in rows) {
			if (![row isKindOfClass:[NSDictionary class]])
				continue;
			NSNumber *chatId = row[@"id"];
			if ([chatId isKindOfClass:[NSNumber class]])
				[chatIds addObject:chatId];
		}
		if (chatIds.count == 0) {
			[strongSelf showNoChatsSelectedAlert];
			return;
		}
		[strongSelf pushChatPickerWithFixedChats:rows
										selected:chatIds
										   title:TGStr_FolderLinkScreen_Title()
									  completion:^(NSArray *selectedChatIds) {
										  TGFolderEditorViewController *innerSelf = weakSelf;
										  if (!innerSelf)
											  return;
										  [innerSelf finishCreatingInviteLinkWithChatIds:selectedChatIds];
									  }];
	}];
}

- (void)finishCreatingInviteLinkWithChatIds:(NSArray *)chatIds {
	if (chatIds.count == 0) {
		[self showNoChatsSelectedAlert];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGFolderService createInviteLinkForFolder:self.folderId name:@"" chatIds:chatIds
									  completion:^(TDChatFolderInviteLink *link, TDError *error) {
										  if (error || !link) {
											  TGAlertView *alert = [[TGAlertView alloc]
													  initWithTitle:TGStr_FolderLinkScreen_Title()
															message:TGStr_ChatListFilter_CreateLinkUnknownError()
													  cancelButtonTitle:TGStr_Common_OK()
															okButtonTitle:nil
													  completionBlock:nil];
											  [alert show];
											  return;
										  }
										  TGFolderEditorViewController *strongSelf = weakSelf;
										  if (!strongSelf)
											  return;
										  if (strongSelf.draft)
											  strongSelf.draft = [strongSelf.draft withIsShareable:YES];
										  [strongSelf loadInviteLinks];
									  }];
}

- (void)openLinkActionsForLink:(TDChatFolderInviteLink *)link {
	self.activeLink = link;
	[self.view endEditing:YES];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:link.inviteLink
					  delegate:self
				   otherTitles:@[ TGStr_GroupInfo_InviteLink_CopyLink(),
						   TGStr_FolderLinkScreen_ContextActionNameLink(),
						   TGStr_Business_Links_DeleteItemConfirmationAction() ]
			  destructiveIndex:2
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kLinkSheetTag;
	CGRect rect = [self rectForStableIdentifier:[NSString stringWithFormat:@"link.%@", link.inviteLink ?: @""]];
	[sheet tg_showFromRect:rect inView:self.tableView];
}

- (void)renameActiveLink {
	TDChatFolderInviteLink *link = self.activeLink;
	if (!link)
		return;
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_InviteLink_Create_LinkNameTitle()
				  message:nil
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	alert.tag = kRenameLinkAlertTag;
	[alert textFieldAtIndex:0].text = link.name;
	[alert show];
}

- (void)pushChatPickerForEditingLink:(TDChatFolderInviteLink *)link withName:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[TGFolderService shareableChatsInFolder:self.folderId completion:^(NSArray *chats, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGFolderSupport showFolderErrorAlert:error];
			return;
		}
		NSArray *rows = [chats isKindOfClass:[NSArray class]] ? chats : @[];
		NSArray *currentChatIds = link.chatIds;
		[strongSelf pushChatPickerWithFixedChats:rows
										selected:currentChatIds
										   title:TGStr_FolderLinkScreen_Title()
									  completion:^(NSArray *selectedChatIds) {
										  TGFolderEditorViewController *innerSelf = weakSelf;
										  if (!innerSelf)
											  return;
										  [innerSelf finishEditingLink:link name:name chatIds:selectedChatIds];
									  }];
	}];
}

- (void)finishEditingLink:(TDChatFolderInviteLink *)link name:(NSString *)name chatIds:(NSArray *)chatIds {
	if (chatIds.count == 0) {
		[self showNoChatsSelectedAlert];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGFolderService editInviteLink:link.inviteLink
						forFolder:self.folderId
							 name:name
						  chatIds:chatIds
					   completion:^(TDChatFolderInviteLink *updated, TDError *error) {
						   if (error || !updated) {
							   TGAlertView *alert = [[TGAlertView alloc]
									   initWithTitle:TGStr_FolderLinkScreen_Title()
												message:TGStr_Login_UnknownError()
									  cancelButtonTitle:TGStr_Common_OK()
										okButtonTitle:nil
									  completionBlock:nil];
							   [alert show];
							   return;
						   }
						   [weakSelf loadInviteLinks];
					   }];
}

- (void)deleteLink:(TDChatFolderInviteLink *)link {
	__weak typeof(self) weakSelf = self;
	[TGFolderService deleteInviteLink:link.inviteLink forFolder:self.folderId
						 completion:^(TDError *error) {
							 TGFolderEditorViewController *strongSelf = weakSelf;
							 if (!strongSelf)
								 return;
							 if (error) {
								 TGAlertView *alert = [[TGAlertView alloc]
										 initWithTitle:TGStr_FolderLinkScreen_Title()
											   message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
									 cancelButtonTitle:TGStr_Common_OK()
										okButtonTitle:nil
									  completionBlock:nil];
								 [alert show];
								 return;
							 }
							 [strongSelf.inviteLinks removeObject:link];
							 strongSelf.activeLink = nil;
							 [strongSelf refreshScreen];
						 }];
}

#pragma mark - link sheet and rename alert

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != kRenameLinkAlertTag || buttonIndex == alertView.cancelButtonIndex)
		return;
	TDChatFolderInviteLink *link = self.activeLink;
	if (!link)
		return;
	NSString *name = [alertView textFieldAtIndex:0].text;
	[self pushChatPickerForEditingLink:link withName:name];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == kLinkSheetTag) {
		TDChatFolderInviteLink *link = self.activeLink;
		if (!link)
			return;
		if (index == sheet.destructiveButtonIndex) {
			[self deleteLink:link];
			return;
		}
		if (index == 0) {
			[UIPasteboard generalPasteboard].string = link.inviteLink;
			return;
		}
		if (index == 1)
			[self renameActiveLink];
	}
}

@end
