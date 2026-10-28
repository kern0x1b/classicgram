#import "TGActionSheet.h"
#import "TDError.h"
#import "TGFolderSupport.h"
#import "TGSnackbar.h"
#import "TGFolderLinksNotice.h"
#import "TGFriendlyError.h"
#import "TGFolderEditorInternal.h"
#import "TGClient+ChatList.h"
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
	[[TGClient shared] inviteLinksForFolder:self.folderId completion:^(NSArray *links, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *notice = TGFolderLinksNoticeText(error != nil, strongSelf.inviteLinks.count);
		if (notice.length) {
			[TGSnackbar showInView:strongSelf.view text:notice seconds:3 onCommit:nil];
			[strongSelf refreshScreen];
			return;
		}
		if (error)
			return;
		NSMutableArray *kept = [NSMutableArray array];
		if ([links isKindOfClass:[NSArray class]]) {
			for (NSDictionary *link in links) {
				if ([link isKindOfClass:[NSDictionary class]] && [link[@"link"] isKindOfClass:[NSString class]])
					[kept addObject:link];
			}
		}
		strongSelf.inviteLinks = kept;
		[strongSelf refreshScreen];
	}];
}

- (NSArray *)inviteLinkRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *link in self.inviteLinks) {
		NSString *name = link[@"name"];
		NSString *url = link[@"link"];
		NSArray *chatIds = link[@"chatIds"];
		NSInteger count = [chatIds isKindOfClass:[NSArray class]] ? (NSInteger)chatIds.count : 0;
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"link.%@", url]
														  title:([name isKindOfClass:[NSString class]] && name.length) ? name : url
													   subtitle:TGStr_FolderLinkPreview_TextAddChatsCount(count)
														 action:^{
															 [weakSelf openLinkActionsForLink:link];
														 }];
		row.removeTitle = TGStr_Common_Delete();
		row.removeAction = ^{
			[weakSelf deleteLink:link];
		};
		[rows addObject:row];
	}
	[rows addObject:[TGTableRow actionRowWithIdentifier:@"link.new"
												  title:TGStr_ChatListFilter_CreateLinkNew()
												enabled:![self draftHasExcludeOrFilterSet]
												 action:^{
													 [weakSelf createInviteLink];
												 }]];
	return rows;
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
	[[TGClient shared] shareableChatsInFolder:self.folderId completion:^(NSArray *chats, TDError *error) {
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
	[[TGClient shared] createInviteLinkForFolder:self.folderId name:@"" chatIds:chatIds
									  completion:^(NSDictionary *link, TDError *error) {
		if (error || ![link isKindOfClass:[NSDictionary class]]) {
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
			strongSelf.draft[@"isShareable"] = @(YES);
		[strongSelf loadInviteLinks];
	}];
}

- (void)openLinkActionsForLink:(NSDictionary *)link {
	self.activeLink = link;
	[self.view endEditing:YES];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:link[@"link"]
					  delegate:self
				   otherTitles:@[ TGStr_GroupInfo_InviteLink_CopyLink(),
					   TGStr_FolderLinkScreen_ContextActionNameLink(),
					   TGStr_Business_Links_DeleteItemConfirmationAction() ]
			  destructiveIndex:2
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kLinkSheetTag;
	NSInteger index = [self.inviteLinks indexOfObject:link];
	UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:index inSection:3]];
	[sheet tg_showFromRect:cell.frame inView:self.tableView];
}

- (void)renameActiveLink {
	NSDictionary *link = self.activeLink;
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
	NSString *name = link[@"name"];
	if ([name isKindOfClass:[NSString class]])
		[alert textFieldAtIndex:0].text = name;
	[alert show];
}

- (void)pushChatPickerForEditingLink:(NSDictionary *)link withName:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] shareableChatsInFolder:self.folderId completion:^(NSArray *chats, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGFolderSupport showFolderErrorAlert:error];
			return;
		}
		NSArray *rows = [chats isKindOfClass:[NSArray class]] ? chats : @[];
		NSArray *currentChatIds = [link[@"chatIds"] isKindOfClass:[NSArray class]] ? link[@"chatIds"] : @[];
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

- (void)finishEditingLink:(NSDictionary *)link name:(NSString *)name chatIds:(NSArray *)chatIds {
	if (chatIds.count == 0) {
		[self showNoChatsSelectedAlert];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] editInviteLink:link[@"link"]
							forFolder:self.folderId
								 name:name
							  chatIds:chatIds
						   completion:^(NSDictionary *updated, TDError *error) {
							   if (error || ![updated isKindOfClass:[NSDictionary class]]) {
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

- (void)deleteLink:(NSDictionary *)link {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] deleteInviteLink:link[@"link"] forFolder:self.folderId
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
	NSDictionary *link = self.activeLink;
	if (!link)
		return;
	NSString *name = [alertView textFieldAtIndex:0].text ?: @"";
	[self pushChatPickerForEditingLink:link withName:name];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == kLinkSheetTag) {
		NSDictionary *link = self.activeLink;
		if (!link)
			return;
		if (index == sheet.destructiveButtonIndex) {
			[self deleteLink:link];
			return;
		}
		if (index == 0) {
			[UIPasteboard generalPasteboard].string = link[@"link"];
			return;
		}
		if (index == 1)
			[self renameActiveLink];
	}
}

@end
